import 'package:wallet_monitor/core/config/json_config.dart';
import 'package:wallet_monitor/core/config/json_fields.dart';
import 'package:wallet_monitor/core/config/template_fill.dart';

class AlertsInboxText {
  AlertsInboxText.fromJson(Json json)
    : _titleWithUnread = json.text('titleWithUnread'),
      title = json.text('title'),
      markAllRead = json.text('markAllRead'),
      details = json.text('details'),
      clear = json.text('clear'),
      empty = json.text('empty'),
      badgeOverflow = json.text('badgeOverflow'),
      _itemTitle = json.text('itemTitle'),
      _itemSubtitle = json.text('itemSubtitle');

  final String _titleWithUnread;
  final String title;
  final String markAllRead;
  final String details;
  final String clear;
  final String empty;
  final String badgeOverflow;
  final String _itemTitle;
  final String _itemSubtitle;

  String titleWithUnread({required int n}) => _titleWithUnread.fill({'n': n});

  String itemTitle({
    required String label,
    required String coin,
    required String usd,
  }) => _itemTitle.fill({'label': label, 'coin': coin, 'usd': usd});

  String itemSubtitle({
    required String sz,
    required String px,
    required String time,
    required String threshold,
  }) => _itemSubtitle.fill({
    'sz': sz,
    'px': px,
    'time': time,
    'threshold': threshold,
  });
}
