/// Who may challenge a user — the target's privacy setting, used to gate the
/// Challenge button on their profile.
enum ChallengePolicy { everyone, friends, nobody }

/// Maps the backend wire value (`EVERYONE`/`FRIENDS`/`NOBODY`) to the enum,
/// defaulting to [ChallengePolicy.everyone] for a missing/unknown value.
ChallengePolicy challengePolicyFromWire(String? wire) => switch (wire) {
  'FRIENDS' => .friends,
  'NOBODY' => .nobody,
  _ => .everyone,
};

/// Whether a viewer who [isFriend] with the target may challenge them, per the
/// target's [policy]. Strict: Everyone → anyone, Friends → friends only,
/// Nobody → no one.
bool canChallenge(ChallengePolicy policy, {required bool isFriend}) =>
    switch (policy) {
      .everyone => true,
      .friends => isFriend,
      .nobody => false,
    };
