class MessagingMessageModel {
  final String from;
  final String label;
  final String? text;
  final bool isPresent;
  final String? sentAt;
  final String? sentAtDisplay;

  MessagingMessageModel({
    required this.from,
    required this.label,
    this.text,
    required this.isPresent,
    this.sentAt,
    this.sentAtDisplay,
  });

  factory MessagingMessageModel.fromJson(Map<String, dynamic> json) {
    return MessagingMessageModel(
      from: json['from'] as String? ?? '',
      label: json['label'] as String? ?? '',
      text: json['text'] as String?,
      isPresent: json['is_present'] as bool? ?? false,
      sentAt: json['sent_at'] as String?,
      sentAtDisplay: json['sent_at_display'] as String?,
    );
  }
}

class MessagingUi {
  final bool showEmployerMessage;
  final bool showUserResponse;
  final bool showRespondInput;
  final bool userHasReplied;
  final bool employerHasMessage;

  MessagingUi({
    required this.showEmployerMessage,
    required this.showUserResponse,
    required this.showRespondInput,
    required this.userHasReplied,
    required this.employerHasMessage,
  });

  factory MessagingUi.fromJson(Map<String, dynamic> json) {
    return MessagingUi(
      showEmployerMessage: json['show_employer_message'] as bool? ?? false,
      showUserResponse: json['show_user_response'] as bool? ?? false,
      showRespondInput: json['show_respond_input'] as bool? ?? false,
      userHasReplied: json['user_has_replied'] as bool? ?? false,
      employerHasMessage: json['employer_has_message'] as bool? ?? false,
    );
  }
}

class MessagingModel {
  final int applicationId;
  final int jobId;
  final String state;
  final MessagingMessageModel employerMessage;
  final MessagingMessageModel userResponse;
  final MessagingUi ui;
  final bool canRespond;
  final bool hasUserResponded;
  final bool hasEmployerMessage;
  final String respondPlaceholder;

  MessagingModel({
    required this.applicationId,
    required this.jobId,
    required this.state,
    required this.employerMessage,
    required this.userResponse,
    required this.ui,
    required this.canRespond,
    required this.hasUserResponded,
    required this.hasEmployerMessage,
    required this.respondPlaceholder,
  });

  factory MessagingModel.fromJson(Map<String, dynamic> json) {
    return MessagingModel(
      applicationId: json['application_id'] as int? ?? 0,
      jobId: json['job_id'] as int? ?? 0,
      state: json['state'] as String? ?? '',
      employerMessage: MessagingMessageModel.fromJson(
        json['employer_message'] as Map<String, dynamic>? ?? {},
      ),
      userResponse: MessagingMessageModel.fromJson(
        json['user_response'] as Map<String, dynamic>? ?? {},
      ),
      ui: MessagingUi.fromJson(json['ui'] as Map<String, dynamic>? ?? {}),
      canRespond: json['can_respond'] as bool? ?? false,
      hasUserResponded: json['has_user_responded'] as bool? ?? false,
      hasEmployerMessage: json['has_employer_message'] as bool? ?? false,
      respondPlaceholder:
          json['respond_placeholder'] as String? ?? 'Respond...',
    );
  }
}
