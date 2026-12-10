import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/models/core_text/core_api_text.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';
import 'package:wallet_monitor/features/trades/domain/entities/gap_reason.dart';
import 'package:wallet_monitor/features/trades/domain/entities/older_fills_error.dart';
import 'package:wallet_monitor/features/trades/domain/entities/sync_gap.dart';

class TradesGapsText {
  TradesGapsText.fromJson(Json json)
    : interrupted = json.text('interrupted'),
      recovering = json.text('recovering'),
      _couldNotRecover = json.text('couldNotRecover'),
      tooManyToRecover = json.text('tooManyToRecover'),
      tooManyInRange = json.text('tooManyInRange'),
      noLongerAvailable = json.text('noLongerAvailable');

  final String interrupted;
  final String recovering;
  final String _couldNotRecover;
  final String tooManyToRecover;
  final String tooManyInRange;
  final String noLongerAvailable;

  String couldNotRecover({required String error}) =>
      _couldNotRecover.fill({'error': error});

  String of(SyncGap gap, CoreApiText api) => switch (gap.reason) {
    GapReason.recovering => recovering,
    GapReason.interrupted => interrupted,
    GapReason.couldNotRecover => couldNotRecover(
      error: gap.error == null ? '' : api.of(gap.error!),
    ),
    GapReason.tooManyToRecover => tooManyToRecover,
    GapReason.noLongerAvailable => noLongerAvailable,
  };

  String older(OlderFillsError e, CoreApiText api) =>
      e.cause == null ? tooManyInRange : api.of(e.cause!);
}
