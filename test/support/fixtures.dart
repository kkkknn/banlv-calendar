import 'package:banlv_calendar/models/models.dart';

/// Legacy sample rotations used only by tests that exercise the rotation
/// engine/UI. Production starts with an empty template list so every user
/// creates their own rhythm.
const List<RotationTemplate> testStarterTemplates = <RotationTemplate>[
  RotationTemplate(
    id: 'tpl_2d2n2o',
    name: '白白夜夜休休',
    sequence: <String>['day', 'day', 'night', 'night', 'off', 'off'],
    builtIn: true,
  ),
  RotationTemplate(
    id: 'tpl_2on2off',
    name: '上二休二',
    sequence: <String>['day', 'day', 'off', 'off'],
    builtIn: true,
  ),
  RotationTemplate(
    id: 'tpl_5on2off',
    name: '上五休二',
    sequence: <String>[
      'early',
      'early',
      'early',
      'early',
      'early',
      'off',
      'off',
    ],
    builtIn: true,
  ),
];

AppData seededTestData() =>
    AppData.defaults().copyWith(templates: testStarterTemplates);
