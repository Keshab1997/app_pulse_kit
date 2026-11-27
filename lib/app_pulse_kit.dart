/// Drop-in Flutter kit for zero-cost remote app updates (soft & force),
/// maintenance mode, scheduled in-app notices, and feature flags.
library app_pulse_kit;

export 'src/controller/app_pulse_controller.dart';
export 'src/models/app_version.dart';
export 'src/models/maintenance_config.dart';
export 'src/models/pulse_config.dart';
export 'src/models/pulse_notice.dart';
export 'src/models/pulse_strings.dart';
export 'src/models/update_config.dart';
export 'src/sources/pulse_config_source.dart';
export 'src/storage/pulse_storage.dart';
export 'src/widgets/app_pulse_gate.dart';
export 'src/widgets/force_update_screen.dart';
export 'src/widgets/maintenance_screen.dart';
export 'src/widgets/pulse_debug_sheet.dart';
export 'src/widgets/pulse_feature_builder.dart';
export 'src/widgets/pulse_notice_banner.dart';
export 'src/widgets/soft_update_dialog.dart';
export 'src/widgets/url_helper.dart';
