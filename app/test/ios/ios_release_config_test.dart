// T40.1 TA01–TA05: static checks of the iOS release configuration (repo
// files only, no macOS needed): Info.plist keys of a store build, Time
// Sensitive entitlement, one bundle id and no team in the project, signing
// files kept out of git, and the TestFlight workflow (secrets, triggers,
// artifacts). Failure messages name keys and files, never values.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'ios_firebase_config_test.dart' show parsePlist;

Map<String, Object?> _plist(String path) =>
    parsePlist(File(path).readAsStringSync())! as Map<String, Object?>;

String _text(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

/// `id -> build settings text` of every XCBuildConfiguration of a pbxproj.
Map<String, String> buildConfigurations(String pbxproj) => {
  for (final m in RegExp(
    r'\t\t([0-9A-F]{24}) /\* \w+ \*/ = \{\n\t\t\tisa = XCBuildConfiguration;'
    r'([\s\S]*?)\n\t\t\};',
  ).allMatches(pbxproj))
    m.group(1)!: m.group(2)!,
};

/// `config name -> id` of the configuration list of a native target.
Map<String, String> targetConfigurations(String pbxproj, String target) {
  final list = RegExp(
    '/\\* Build configuration list for PBXNativeTarget "$target" \\*/ = \\{'
    r'[\s\S]*?buildConfigurations = \(([\s\S]*?)\);',
  ).firstMatch(pbxproj);
  if (list == null) {
    return const {};
  }
  return {
    for (final m in RegExp(
      r'([0-9A-F]{24}) /\* (\w+) \*/',
    ).allMatches(list.group(1)!))
      m.group(2)!: m.group(1)!,
  };
}

/// Value of a `KEY = value;` build setting (quotes kept), or null.
String? setting(String config, String key) => RegExp(
  '^\\t+${RegExp.escape(key)} = (.+);\$',
  multiLine: true,
).firstMatch(config)?.group(1);

/// Top-level jobs of a workflow: `name -> text of the job`.
Map<String, String> workflowJobs(String yml) {
  final start = yml.indexOf('\njobs:\n');
  if (start < 0) {
    return const {};
  }
  final body = yml.substring(start + '\njobs:\n'.length);
  final heads = RegExp(
    r'^  ([A-Za-z][\w-]*):\n',
    multiLine: true,
  ).allMatches(body).toList();
  return {
    for (var i = 0; i < heads.length; i++)
      heads[i].group(1)!: body.substring(
        heads[i].start,
        i + 1 < heads.length ? heads[i + 1].start : body.length,
      ),
  };
}

/// Steps of a job: the text from each `- name:` to the next one.
List<String> jobSteps(String job) {
  final heads = RegExp(
    '^      - name: ',
    multiLine: true,
  ).allMatches(job).toList();
  return [
    for (var i = 0; i < heads.length; i++)
      job.substring(
        heads[i].start,
        i + 1 < heads.length ? heads[i + 1].start : job.length,
      ),
  ];
}

const _runner = 'Runner';
const _appex = 'NapStopLiveActivity';

void main() {
  test('TA01 Info.plist of a store build', () {
    final info = _plist('ios/Runner/Info.plist');
    expect(info['ITSAppUsesNonExemptEncryption'], isFalse);
    for (final k in const [
      'UIFileSharingEnabled',
      'LSSupportsOpeningDocumentsInPlace',
      'NSLocationAlwaysAndWhenInUseUsageDescription',
      'NSLocationAlwaysUsageDescription',
    ]) {
      expect(info.containsKey(k), isFalse, reason: k);
    }
    for (final k in const [
      'NSLocationWhenInUseUsageDescription',
      'NSAlarmKitUsageDescription',
    ]) {
      expect(info[k], isA<String>(), reason: k);
      expect((info[k]! as String).trim(), isNotEmpty, reason: k);
    }
    expect(info['NSSupportsLiveActivities'], isTrue);
    expect(info['UIBackgroundModes'], ['location']);
  });

  group('TA02 Time Sensitive entitlement', () {
    final pbxproj = _text('ios/Runner.xcodeproj/project.pbxproj');

    test('Runner.entitlements: exactly the time-sensitive key', () {
      expect(_plist('ios/Runner/Runner.entitlements'), {
        'com.apple.developer.usernotifications.time-sensitive': true,
      });
    });

    test('CODE_SIGN_ENTITLEMENTS only on the 3 Runner configs', () {
      final lines = RegExp(
        r'^\t+CODE_SIGN_ENTITLEMENTS = (.+);$',
        multiLine: true,
      ).allMatches(pbxproj).map((m) => m.group(1)).toList();
      expect(lines, hasLength(3));
      expect(lines.toSet(), {'Runner/Runner.entitlements'});
      final configs = buildConfigurations(pbxproj);
      final runner = targetConfigurations(pbxproj, _runner);
      expect(runner.keys, unorderedEquals(['Debug', 'Release', 'Profile']));
      for (final MapEntry(:key, :value) in runner.entries) {
        expect(
          setting(configs[value]!, 'CODE_SIGN_ENTITLEMENTS'),
          'Runner/Runner.entitlements',
          reason: key,
        );
      }
    });

    test('the extension has no entitlements file', () {
      final files = Directory('ios/NapStopLiveActivity')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.entitlements'));
      expect(files, isEmpty);
    });

    test('the entitlements file is in no build phase', () {
      expect(pbxproj, contains('/* Runner.entitlements */ = {isa = '));
      expect(pbxproj, isNot(contains('Runner.entitlements in ')));
    });
  });

  group('TA03 one bundle id, no team in the project', () {
    final pbxproj = _text('ios/Runner.xcodeproj/project.pbxproj');
    final configs = buildConfigurations(pbxproj);
    final runner = targetConfigurations(pbxproj, _runner);
    final appex = targetConfigurations(pbxproj, _appex);
    final tests = targetConfigurations(pbxproj, 'RunnerTests');

    test('(a) NAPSTOP_BUNDLE_ID == Firebase plist, Dart options, CI', () {
      final id = RegExp(
        r'^NAPSTOP_BUNDLE_ID\s*=\s*(\S+)\s*$',
        multiLine: true,
      ).firstMatch(_text('ios/Flutter/AppIdentity.xcconfig'))?.group(1);
      expect(id, 'app.napstop');
      final gsp = _plist('ios/Runner/GoogleService-Info.plist');
      expect(gsp['BUNDLE_ID'] == id, isTrue, reason: 'plist BUNDLE_ID');
      final dart = _text('lib/app/firebase/firebase_options_ios.dart');
      expect(dart, contains("iosBundleId: '$id'"));
      final ci = _text('../.github/workflows/ios-compile.yml');
      expect(ci, contains("  IOS_BUNDLE_ID: '$id'\n"));
    });

    test('(b) bundle ids of the 9 configurations', () {
      expect(runner, hasLength(3));
      expect(appex, hasLength(3));
      expect(tests, hasLength(3));
      for (final MapEntry(:key, :value) in runner.entries) {
        expect(
          setting(configs[value]!, 'PRODUCT_BUNDLE_IDENTIFIER'),
          r'"$(NAPSTOP_BUNDLE_ID)"',
          reason: 'Runner $key',
        );
      }
      for (final MapEntry(:key, :value) in appex.entries) {
        expect(
          setting(configs[value]!, 'PRODUCT_BUNDLE_IDENTIFIER'),
          r'"$(NAPSTOP_BUNDLE_ID).LiveActivity"',
          reason: 'extension $key',
        );
      }
      for (final MapEntry(:key, :value) in tests.entries) {
        expect(
          setting(configs[value]!, 'PRODUCT_BUNDLE_IDENTIFIER'),
          'app.napstop.RunnerTests',
          reason: 'RunnerTests $key',
        );
      }
    });

    test('(c) no team; Signing.xcconfig keys free at target level', () {
      expect(pbxproj, isNot(contains('DEVELOPMENT_TEAM')));
      for (final MapEntry(:key, :value) in {
        for (final e in runner.entries) 'Runner ${e.key}': e.value,
        for (final e in appex.entries) 'extension ${e.key}': e.value,
      }.entries) {
        final config = configs[value]!;
        expect(setting(config, 'CODE_SIGN_STYLE'), isNull, reason: key);
        expect(setting(config, 'CODE_SIGN_IDENTITY'), isNull, reason: key);
        expect(
          setting(config, '"CODE_SIGN_IDENTITY[sdk=iphoneos*]"'),
          isNull,
          reason: key,
        );
        expect(setting(config, 'OTHER_CODE_SIGN_FLAGS'), isNull, reason: key);
      }
    });

    test('(d) profile specifier on Release/Profile only', () {
      for (final (target, variable) in const [
        (_runner, 'NAPSTOP_PROFILE_APP'),
        (_appex, 'NAPSTOP_PROFILE_APPEX'),
      ]) {
        final list = target == _runner ? runner : appex;
        for (final MapEntry(:key, :value) in list.entries) {
          expect(
            setting(configs[value]!, 'PROVISIONING_PROFILE_SPECIFIER'),
            key == 'Debug' ? isNull : '"\$($variable)"',
            reason: '$target $key',
          );
        }
      }
    });

    test('(e) xcconfig includes', () {
      final debug = _text('ios/Flutter/Debug.xcconfig').split('\n');
      final release = _text('ios/Flutter/Release.xcconfig').split('\n');
      expect(debug, contains('#include "AppIdentity.xcconfig"'));
      expect(release, contains('#include "AppIdentity.xcconfig"'));
      final diag = release.indexOf('#include? "Diag.xcconfig"');
      final signing = release.indexOf('#include? "Signing.xcconfig"');
      expect(diag, greaterThanOrEqualTo(0));
      expect(signing, greaterThan(diag));
    });
  });

  test('TA04 signing files never go into git', () {
    final lines = _text('../.gitignore').split('\n').map((l) => l.trim());
    for (final entry in const [
      'app/ios/Flutter/Signing.xcconfig',
      '*.p8',
      '*.p12',
      '*.mobileprovision',
      '*.cer',
      '*.csr',
    ]) {
      expect(lines, contains(entry), reason: entry);
    }
  });

  group('TA05 ios-testflight.yml', () {
    final yml = _text('../.github/workflows/ios-testflight.yml');
    final jobs = workflowJobs(yml);
    final header = yml.substring(0, yml.indexOf('\njobs:\n'));

    test('(a) triggers', () {
      final on = RegExp(
        r'^on:\n((?:  .*\n|\n)+)',
        multiLine: true,
      ).firstMatch(yml)?.group(1);
      expect(on, isNotNull);
      expect(on, contains('  workflow_dispatch:\n'));
      expect(on, contains('      mode:\n'));
      expect(on, contains('      internal_only:\n'));
      expect(
        on,
        contains(
          "  push:\n    branches:\n      - 'release/testflight'\n"
          "      - 'ci/tf-dry-*'\n",
        ),
      );
      expect(yml, isNot(contains('pull_request')));
      expect(on, isNot(contains('ci/ios-')), reason: 'ios-compile prefix');
    });

    test('(b) permissions', () {
      expect(header, contains('\npermissions:\n  contents: read\n'));
      expect(RegExp('contents: write').allMatches(yml), hasLength(1));
      expect(jobs['publish-results'], contains('contents: write'));
    });

    test('(c) secrets only in step env of the testflight job', () {
      expect(jobs.keys, containsAll(['plan', 'dry', 'testflight']));
      expect(jobs['testflight'], contains('\n    environment: testflight\n'));
      for (final MapEntry(:key, :value) in jobs.entries) {
        if (key != 'testflight') {
          expect(value, isNot(contains(r'${{ secrets.')), reason: key);
          expect(value, isNot(contains('\n    environment:')), reason: key);
        }
      }
      expect(header, isNot(contains(r'${{ secrets.')));
      for (final line in yml.split('\n')) {
        if (line.contains(r'${{ secrets.')) {
          // Step-level env (10 spaces), never job- or workflow-level env.
          expect(line, startsWith('          '), reason: line.trim());
        }
      }
    });

    test('(d) no define, no diagnostics, no IPA artifact', () {
      for (final s in const [
        '--dart-define',
        'Diag.xcconfig',
        'NAPSTOP_DIAG',
        'set -x',
      ]) {
        expect(yml, isNot(contains(s)), reason: s);
      }
      for (final job in jobs.values) {
        for (final step in jobSteps(job)) {
          if (step.contains('actions/upload-artifact@')) {
            final path = RegExp(r'\n\s+path: (.+)\n').firstMatch(step);
            expect(path, isNotNull);
            expect(path!.group(1), isNot(contains('.ipa')));
            expect(path.group(1), isNot(contains('.xcarchive')));
            expect(path.group(1), contains('/result/'));
          }
        }
      }
    });

    test('(e) Firebase build env and Flutter version', () {
      expect(header, contains("\n  FIREBASE_ANALYTICS_WITHOUT_ADID: 'true'\n"));
      String? flutter(String text) => RegExp(
        r"^  FLUTTER_VERSION: '([^']+)'$",
        multiLine: true,
      ).firstMatch(text)?.group(1);
      final compile = _text('../.github/workflows/ios-compile.yml');
      expect(flutter(yml), isNotNull);
      expect(flutter(yml), flutter(compile));
    });

    test('(f) actions pinned by SHA, checkouts without credentials', () {
      final uses = RegExp(r'uses: (\S+)').allMatches(yml).toList();
      expect(uses, isNotEmpty);
      for (final u in uses) {
        expect(
          RegExp(r'@[0-9a-f]{40}$').hasMatch(u.group(1)!),
          isTrue,
          reason: u.group(1),
        );
      }
      var checkouts = 0;
      for (final job in jobs.values) {
        for (final step in jobSteps(job)) {
          if (step.contains('actions/checkout@')) {
            checkouts++;
            expect(step, contains('persist-credentials: false'));
          }
        }
      }
      expect(checkouts, 4, reason: 'plan, dry, testflight, publish-results');
    });

    test('(g) cleanup always runs', () {
      for (final name in const ['dry', 'testflight']) {
        final cleanup = jobSteps(jobs[name]!)
            .where((s) => s.contains('tf-build.sh cleanup'))
            .toList();
        expect(cleanup, hasLength(1), reason: name);
        expect(cleanup.single, contains('if: always()'), reason: name);
      }
    });

    test('review #1, #2, #5, #6: summary, team id, dSYM, result branch', () {
      // #1: step logs reach summary.md without workflow commands
      // (::add-mask::<team id> would make the D13 filter drop the summary).
      final reads = RegExp(
        r'^\s+(\S+) .*"\$RUNNER_TEMP/steps\.txt"',
        multiLine: true,
      ).allMatches(yml).map((m) => m.group(0)!.trim()).toList();
      final readers = reads.where((l) => !l.contains('tee -a')).toList();
      expect(readers, hasLength(2), reason: 'dry and testflight summaries');
      for (final l in readers) {
        expect(l, startsWith('grep -v "^::" '), reason: l);
      }
      // #2: the team id is a secret, never a variable (no clear text log).
      expect(yml, isNot(contains(r'${{ vars.')));
      expect(yml, contains(r'IOS_TEAM_ID: ${{ secrets.IOS_TEAM_ID }}'));
      // #5: dSYMs only for an uploaded build.
      final dsym = jobSteps(jobs['testflight']!)
          .singleWhere((s) => s.contains('upload-dsyms'));
      expect(dsym, contains("steps.upload.outcome == 'success'"));
      // #6: own result branch prefix (ios-compile.yml also publishes main).
      expect(
        jobs['publish-results'],
        contains(
          r'publish-ci-results.sh "$RUNNER_TEMP/results" "tf/$REF_NAME"',
        ),
      );
    });

    test('upload only after the signed IPA checks', () {
      final steps = jobSteps(jobs['testflight']!);
      int at(String s) => steps.indexWhere((t) => t.contains(s));
      expect(at('git merge-base --is-ancestor'), lessThan(at('Self-tests')));
      expect(at('tf-build.sh signing-setup'), lessThan(at('archive upload')));
      expect(at(r'--ipa "$ipa"'), lessThan(at('tf-build.sh upload ')));
      expect(at(r'--ipa "$ipa"'), greaterThan(at('archive upload')));
      expect(steps[at('tf-build.sh upload ')], isNot(contains('if:')));
    });
  });
}
