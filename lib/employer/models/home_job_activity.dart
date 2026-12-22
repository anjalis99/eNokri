enum JobActivityStage { applied, shortlisted, hired }

class HomeJobActivity {
  const HomeJobActivity({
    required this.jobId,
    required this.jobTitle,
    required this.stage,
    required this.count,
  });

  final String jobId;
  final String jobTitle;
  final JobActivityStage stage;
  final int count;

  static HomeJobActivity? fromJson(Map row) {
    final jobId = row['jobId'];
    final stage = JobActivityStage.values.asNameMap()[row['stage']];
    final count = row['count'];
    if (jobId is! String || stage == null || count is! int || count <= 0) {
      return null;
    }
    return HomeJobActivity(
      jobId: jobId,
      jobTitle: row['jobTitle']?.toString() ?? '',
      stage: stage,
      count: count,
    );
  }

  Map<String, dynamic> toJson() => {
    'jobId': jobId,
    'jobTitle': jobTitle,
    'stage': stage.name,
    'count': count,
  };
}

/// Uses the first count as a baseline and reconciles local actions with API totals.
class HomeJobActivityTracker {
  HomeJobActivityTracker([Map<String, dynamic>? saved]) {
    _readCounts(saved?['counts'], _counts);
    _readCounts(saved?['awaitingCount'], _awaitingCount);
    final actions = saved?['actions'];
    if (actions is List) _actions.addAll(actions.whereType<String>());

    final pending = saved?['pending'];
    if (pending is List) {
      _pending.addAll(
        pending.whereType<Map>().map(HomeJobActivity.fromJson).whereType<HomeJobActivity>(),
      );
    }
  }

  final _counts = <String, int>{};
  final _awaitingCount = <String, int>{};
  final _actions = <String>{};
  final _pending = <HomeJobActivity>[];

  HomeJobActivity? get next => _pending.isEmpty ? null : _pending.first;

  HomeJobActivity? nextForStage(JobActivityStage stage) {
    for (final activity in _pending) {
      if (activity.stage == stage) return activity;
    }
    return null;
  }

  bool dismiss(HomeJobActivity activity) => _pending.remove(activity);

  int countFor(String jobId, JobActivityStage stage) {
    final key = _key(jobId, stage);
    return (_counts[key] ?? 0) + (_awaitingCount[key] ?? 0);
  }

  bool observe({
    required String jobId,
    required String jobTitle,
    required JobActivityStage stage,
    required int count,
    bool allowDecrease = true,
  }) {
    final key = _key(jobId, stage);
    final previous = _counts[key];
    if (previous == count ||
        count < 0 ||
        jobId.isEmpty ||
        (!allowDecrease && previous != null && count < previous)) {
      return false;
    }
    _counts[key] = count;
    if (previous == null) {
      _consumeLocal(key, count);
    } else if (count > previous) {
      final newCount = _consumeLocal(key, count - previous);
      if (newCount > 0) _enqueue(jobId, jobTitle, stage, newCount);
    }
    return true;
  }

  bool record({
    required String jobId,
    required String jobTitle,
    required JobActivityStage stage,
    required String applicationId,
    int? countBeforeAction,
  }) {
    if (jobId.isEmpty || applicationId.isEmpty) return false;
    final key = _key(jobId, stage);
    if (!_actions.add('$key/$applicationId')) return false;
    // A refresh can observe the successful hire before its request returns.
    if (countBeforeAction != null && (_counts[key] ?? 0) > countBeforeAction) {
      return true;
    }
    _awaitingCount.update(key, (value) => value + 1, ifAbsent: () => 1);
    _enqueue(jobId, jobTitle, stage, 1);
    return true;
  }

  void dismissNext() {
    if (_pending.isNotEmpty) _pending.removeAt(0);
  }

  Map<String, dynamic> toJson() => {
    'counts': Map<String, int>.of(_counts),
    'awaitingCount': Map<String, int>.of(_awaitingCount),
    'actions': _actions.toList(),
    'pending': _pending.map((activity) => activity.toJson()).toList(),
  };

  static String _key(String jobId, JobActivityStage stage) => '${stage.name}/$jobId';

  static void _readCounts(Object? source, Map<String, int> target) {
    if (source is! Map) return;
    for (final entry in source.entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is String && value is int && value >= 0) target[key] = value;
    }
  }

  int _consumeLocal(String key, int increase) {
    final waiting = _awaitingCount[key] ?? 0;
    if (waiting <= increase) {
      _awaitingCount.remove(key);
      return increase - waiting;
    }
    _awaitingCount[key] = waiting - increase;
    return 0;
  }

  void _enqueue(String jobId, String title, JobActivityStage stage, int count) {
    final index = _pending.indexWhere(
      (activity) => activity.jobId == jobId && activity.stage == stage,
    );
    if (index >= 0) {
      final previous = _pending[index];
      _pending[index] = HomeJobActivity(
        jobId: jobId,
        jobTitle: title.isEmpty ? previous.jobTitle : title,
        stage: stage,
        count: previous.count + count,
      );
      return;
    }

    _pending.add(HomeJobActivity(
      jobId: jobId,
      jobTitle: title,
      stage: stage,
      count: count,
    ));
  }
}
