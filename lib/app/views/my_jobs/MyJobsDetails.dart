import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../shared/rejection_reason.dart';
import '../../controllers/my_jobs_controller.dart';
import '../../data/api_config.dart';
import '../../data/api_service.dart';
import '../../data/application_model.dart';
import '../../data/messaging_model.dart';
import '../../data/user_storage.dart';
import '../../themes/app_colors.dart';
import '../../widgets/application_rejection_reason.dart';
import '../../widgets/expandable_description.dart';
import '../../widgets/job_status_badge.dart';
import '../../widgets/skill_chip.dart';
import '../../utils/app_utils.dart';
import '../../utils/application_status_utils.dart';

class MyJobDetail extends StatefulWidget {
  const MyJobDetail({super.key});

  @override
  State<MyJobDetail> createState() => _MyJobDetailState();
}

class _MyJobDetailState extends State<MyJobDetail> {
  late final ApplicationModel app;
  bool _hasApp = false;
  MyJobsController? _jobs;
  final _replyController = TextEditingController();
  bool _isSending = false;

  // Fresh messaging data loaded from job detail API
  MessagingModel? _freshMessaging;
  String? _freshRejectionReason;
  HiredJobDetails? _freshJobDetails;
  bool _loadingMessaging = false;

  // Optimistic local copy of the just-sent user response
  String? _sentUserResponse;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is! ApplicationModel) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        AppUtils.showError('something_went_wrong'.tr);
        AppUtils.safeBack();
      });
      return;
    }
    app = args;
    _hasApp = true;
    if (Get.isRegistered<MyJobsController>()) {
      _jobs = Get.find<MyJobsController>();
      _jobs?.fetchApplications(silent: true);
    }
    if (app.jobId > 0) _fetchFreshMessaging();
  }

  Future<void> _fetchFreshMessaging() async {
    final storage = UserStorage();
    final token = storage.token;
    setState(() => _loadingMessaging = true);
    try {
      final res = await ApiService().getAuth(
        ApiConfig.jobDetailEndpoint(app.jobId),
      );
      if (res is! Map || res['success'] != true || !mounted ||
          token != storage.token || !storage.isLoggedIn) {
        return;
      }
      final data = res['data'];
      if (data is! Map) return;
      final jobData = data['job'];
      final messagingJson = jobData is Map ? jobData['messaging'] : null;
      final applicationData = <String, dynamic>{
        if (jobData is Map) ...jobData.cast(),
        ...data.cast(),
      };
      final status = ApplicationStatusUtils.fromJson(applicationData).status;
      final reason = status == 'rejected'
          ? rejectionReasonFromJson(applicationData, allowGenericReason: true)
          : null;
      setState(() {
        _freshRejectionReason = reason;
        _freshJobDetails = ApplicationModel.hiredJobDetailsFromResponse(res);
        if (messagingJson is Map<String, dynamic>) {
          _freshMessaging = MessagingModel.fromJson(messagingJson);
          // Clear local copy once server data has the reply.
          _sentUserResponse = null;
        }
      });
    } catch (_) {
      // silently fall back to app.messaging from list
    } finally {
      if (mounted) setState(() => _loadingMessaging = false);
    }
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    setState(() => _isSending = true);
    final errorMsg = await Get.find<MyJobsController>().respondToEmployer(
      app.jobId,
      text,
    );
    if (!mounted) return;
    setState(() => _isSending = false);
    if (errorMsg == null) {
      // Show bubble immediately (optimistic UI)
      setState(() => _sentUserResponse = text);
      _replyController.clear();
      // Refresh messaging state from server
      _fetchFreshMessaging();
      AppUtils.showSuccess('response_sent'.tr);
    } else {
      AppUtils.showError(errorMsg);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasApp) {
      return const Scaffold(
        body: SizedBox.shrink(),
      );
    }
    final jobs = _jobs;
    if (jobs == null) return _buildApplication(context, app);
    return Obx(() {
      final latest = jobs.applicationById(app.id);
      return _buildApplication(context, latest ?? app);
    });
  }

  Widget _buildApplication(BuildContext context, ApplicationModel app) {
    final job = app.job;
    final mobile = app.employerMobile ?? _freshJobDetails?.mobile;
    final location = job.location.isNotEmpty ? job.location : _freshJobDetails?.location ?? '';
    // Use fresh messaging from job detail API; fall back to list data
    final messaging = _freshMessaging ?? app.messaging;
    final showRespondBar =
        messaging != null &&
        messaging.canRespond &&
        messaging.ui.showRespondInput;

    return Scaffold(
      backgroundColor: _detailBackground,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: _detailBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 64,
        leadingWidth: 76,
        leading: Center(
          child: SizedBox.square(
            dimension: 44,
            child: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: AppUtils.safeBack,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: _detailText,
                side: const BorderSide(color: _detailDivider),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.chevron_left_rounded, size: 24),
            ),
          ),
        ),
        actions: const [SizedBox(width: 76)],
        titleSpacing: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'application_detail'.tr,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: _detailText,
            ),
          ),
        ),
        centerTitle: true,
      ),
      body: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: 'Poppins', color: _detailText),
        child: Column(
          children: [
            Expanded(
              child: SafeArea(
                top: false,
                bottom: !showRespondBar,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, showRespondBar ? 8 : 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _JobSummaryCard(app: app, location: location),
                      const SizedBox(height: 12),
                      _ApplicationStatusCard(
                        app: app,
                        rejectionReason: _freshRejectionReason ?? app.rejectionReason,
                      ),
                      const SizedBox(height: 16),
                      _SectionTitle('application_detail_applicant_info'.tr),
                      const SizedBox(height: 8),
                      _DetailCard(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        child: Column(
                          children: [
                            _InfoRow(label: 'full_name'.tr, value: app.fullName),
                            _detailSeparator,
                            _InfoRow(label: 'mobile_number'.tr, value: app.mobile),
                            _detailSeparator,
                            _InfoRow(label: 'date_of_birth'.tr, value: app.dateOfBirthDisplay),
                            _detailSeparator,
                            if (app.hasResume && app.resumeUrl?.isNotEmpty == true)
                              _ApplicantRow(
                                label: 'resume'.tr,
                                child: _ResumeButton(resumeUrl: app.resumeUrl!),
                              )
                            else
                              _InfoRow(label: 'resume'.tr, value: ''),
                            if (app.description.trim().isNotEmpty) ...[
                              _detailSeparator,
                              _ApplicantRow(
                                label: 'description_optional'.tr,
                                child: ExpandableDescription(
                                  text: app.description,
                                  showChevron: false,
                                  minimumToggleHeight: 44,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: _detailText,
                                    fontWeight: FontWeight.w500,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _SectionTitle('application_detail_job_description'.tr),
                      const SizedBox(height: 8),
                      _DetailCard(
                        child: job.description.trim().isEmpty
                            ? Text(
                                'no_description_added'.tr,
                                style: const TextStyle(fontSize: 13, color: _detailMuted),
                              )
                            : ExpandableDescription(
                                text: job.description,
                                minimumToggleHeight: 44,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: _detailText,
                                  height: 1.55,
                                ),
                              ),
                      ),
                      const SizedBox(height: 20),
                      if (app.status == 'hired' && mobile != null) ...[
                        _DetailCard(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          child: _InfoRow(
                            label: 'employer_mobile_number'.tr,
                            value: mobile,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // -- Qualifications -------------------------------------------
                      if (job.qualifications.isNotEmpty) ...[
                        _SectionTitle('required_qualifications'.tr),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: job.qualifications
                                .map(
                                  (q) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 22,
                                          height: 22,
                                          decoration: const BoxDecoration(
                                            color: AppColors.orange,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: 14,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            q,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textDark,
                                              height: 1.4,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // -- Skills ---------------------------------------------------
                      if (job.skills.isNotEmpty) ...[
                        _SectionTitle('required_skills'.tr),
                        const SizedBox(height: 10),
                        Wrap(
                          children: job.skills
                              .map((s) => SkillChip(label: s))
                              .toList(),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // -- Messaging ------------------------------------------------
                      if (_loadingMessaging)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            ),
                          ),
                        )
                      else if (messaging != null &&
                          messaging.ui.showEmployerMessage) ...[
                        _EmployerMessageCard(
                          messaging: messaging,
                          localUserResponse: _sentUserResponse,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (showRespondBar)
              _RespondBar(
                controller: _replyController,
                isSending: _isSending,
                placeholder: messaging.respondPlaceholder,
                onSend: _sendReply,
              ),
          ],
        ),
      ),
    );
  }
}

const _detailBlue = Color(0xFF0B4F96);
const _detailOrange = Color(0xFFC2500F);
const _detailBackground = Color(0xFFFAF8F5);
const _detailPeach = Color(0xFFFDEEE4);
const _detailLightBlue = Color(0xFFEAF2FB);
const _detailChip = Color(0xFFF3EFEA);
const _detailGreen = Color(0xFF176B3A);
const _detailGreenSurface = Color(0xFFE3F3EA);
const _detailText = Color(0xFF1A1A1A);
const _detailMuted = Color(0xFF777777);
const _detailDivider = Color(0xFFF0EBE5);
const _detailSeparator = Divider(height: 1, thickness: 1, color: _detailDivider);

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x123C2814),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      child: child,
    );
  }
}

class _JobSummaryCard extends StatelessWidget {
  const _JobSummaryCard({required this.app, required this.location});

  final ApplicationModel app;
  final String location;

  @override
  Widget build(BuildContext context) {
    final job = app.job;
    final title = job.title.isNotEmpty ? job.title : app.jobTitle;
    final company = app.employerName.isNotEmpty ? app.employerName : job.employer;
    return _DetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _detailPeach,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.business_outlined,
                  color: _detailOrange,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (company.isNotEmpty)
                      Text(
                        company,
                        style: const TextStyle(fontSize: 13, color: _detailMuted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (location.isNotEmpty || job.salaryDisplay.isNotEmpty) ...[
            const SizedBox(height: 14),
            _detailSeparator,
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: location.isEmpty
                      ? const SizedBox.shrink()
                      : Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: _detailOrange,
                              size: 15,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                location,
                                style: const TextStyle(
                                  color: _detailMuted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                if (job.salaryDisplay.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      job.salaryDisplay,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: _detailBlue,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (job.jobType.isNotEmpty ||
              job.openingsLabel.isNotEmpty ||
              job.experience.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (job.jobType.isNotEmpty)
                  _Chip(label: job.jobType, icon: Icons.access_time_outlined),
                if (job.openingsLabel.isNotEmpty)
                  _Chip(label: job.openingsLabel, icon: Icons.person_outline),
                if (job.experience.isNotEmpty)
                  _Chip(
                    label: 'application_detail_experience'.trParams({
                      'years': job.experience,
                    }),
                    icon: Icons.star_border,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ApplicationStatusCard extends StatelessWidget {
  const _ApplicationStatusCard({required this.app, this.rejectionReason});

  final ApplicationModel app;
  final String? rejectionReason;

  @override
  Widget build(BuildContext context) {
    final status = JobStatusBadge.displayLabelFor(app.status, label: app.statusLabel);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _detailGreenSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: Colors.white,
                foregroundColor: _detailGreen,
                child: Icon(Icons.check_rounded, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('application_status'.tr, style: _statusCaption),
                    Text(
                      status,
                      style: const TextStyle(
                        color: _detailGreen,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (app.appliedAtDisplay.isNotEmpty || app.appliedAt.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('applied_on'.tr, textAlign: TextAlign.end, style: _statusCaption),
                      Text(
                        app.appliedAtDisplay.isNotEmpty
                            ? app.appliedAtDisplay
                            : app.appliedAt,
                        textAlign: TextAlign.end,
                        style: _statusCaption,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (app.status == 'rejected' && rejectionReason != null) ...[
            const SizedBox(height: 12),
            ApplicationRejectionReason(reason: rejectionReason!),
          ],
        ],
      ),
    );
  }

  static const _statusCaption = TextStyle(
    color: Color(0xFF46715A),
    fontSize: 11,
    height: 1.35,
  );
}

class _ApplicantRow extends StatelessWidget {
  const _ApplicantRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 116,
              child: Text(
                label,
                style: const TextStyle(fontSize: 13, color: _detailMuted),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final hasValue = value.trim().isNotEmpty;
    return _ApplicantRow(
      label: label,
      child: Text(
        hasValue ? value : 'not_provided'.tr,
        style: TextStyle(
          fontSize: 13,
          color: hasValue ? _detailText : _detailMuted,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _ResumeButton extends StatelessWidget {
  const _ResumeButton({required this.resumeUrl});

  final String resumeUrl;

  Future<void> _open() async {
    final uri = Uri.parse(resumeUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _open,
      style: TextButton.styleFrom(
        backgroundColor: _detailLightBlue,
        foregroundColor: _detailBlue,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.description_outlined, size: 16),
          const SizedBox(width: 6),
          Flexible(child: Text('view_resume'.tr, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 34),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _detailChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _detailMuted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

// -- Employer message card -----------------------------------------------------
class _EmployerMessageCard extends StatelessWidget {
  final MessagingModel messaging;
  final String? localUserResponse;
  const _EmployerMessageCard({required this.messaging, this.localUserResponse});

  @override
  Widget build(BuildContext context) {
    final emp = messaging.employerMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section heading
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.mark_chat_read_outlined,
                size: 16,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'employer_message'.tr,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Message card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F4FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sender row
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.business_center_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          emp.label,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        if (emp.sentAtDisplay != null)
                          Text(
                            emp.sentAtDisplay!,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFD0DCF8)),
              const SizedBox(height: 12),
              Text(
                emp.text ?? '',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textDark,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),

        // User replied ? show reply bubble (server data OR optimistic local)
        Builder(
          builder: (context) {
            final responseText =
                (messaging.userResponse.text?.isNotEmpty == true)
                ? messaging.userResponse.text!
                : (localUserResponse ?? '');
            if (responseText.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.70,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          responseText,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white,
                            height: 1.45,
                          ),
                        ),
                        if (messaging.userResponse.sentAtDisplay != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            messaging.userResponse.sentAtDisplay!,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// -- Fixed bottom respond bar --------------------------------------------------
class _RespondBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isSending;
  final String placeholder;
  final VoidCallback onSend;

  const _RespondBar({
    required this.controller,
    required this.isSending,
    required this.placeholder,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 10,
        bottom: bottomInset > 0 ? bottomInset + 10 : bottomPadding + 10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Input field
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 130),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F4F7),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: controller,
                maxLines: null,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textDark,
                  height: 1.4,
                ),
                decoration: InputDecoration(
                  hintText: placeholder,
                  hintStyle: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 14,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Send button
          GestureDetector(
            onTap: isSending ? null : onSend,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: isSending
                    ? AppColors.primary.withOpacity(0.6)
                    : AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: isSending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
