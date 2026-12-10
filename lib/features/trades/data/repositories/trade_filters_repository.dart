import 'package:wallet_monitor/core/storage/app_storage.dart';
import 'package:wallet_monitor/features/trades/data/models/trade_filters_model.dart';
import 'package:wallet_monitor/features/trades/domain/entities/trade_filters.dart';

// Last symbol / side filter per wallet, per profile. Survives a web refresh
// and the OS killing the app in the background.
class TradeFiltersRepository {
  TradeFiltersRepository({required this.profileId, required this._storage});

  final String profileId;
  final AppStorage _storage;

  TradeFilters read(String address) => TradeFiltersModel.fromJson(
    _storage.readJson(AppStorage.filtersKey(profileId, address)),
  );

  Future<void> save(String address, TradeFilters filters) => _storage.writeJson(
    AppStorage.filtersKey(profileId, address),
    TradeFiltersModel.toJson(filters),
  );
}
