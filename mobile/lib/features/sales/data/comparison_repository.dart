import '../../../core/network/api_client.dart';

class ComparedOffer {
  ComparedOffer.fromJson(Map<String, dynamic> r)
    : id = r['id'],
      source = r['source'],
      quantity = r['quantity'],
      unit = r['unit'],
      price = r['price_pkr'],
      basis = r['price_basis'],
      gross = r['gross_pkr'],
      known = r['known_cost_pkr'],
      net = r['net_pkr'],
      perMaund = r['net_per_maund_pkr'],
      maximum = r['maximum_pkr'],
      rank = r['rank'],
      tied = r['tied'],
      couldLead = r['could_match_or_lead'] == true,
      costs = Map<String, String?>.from(r['costs'] as Map),
      percent = r['commission_pct'];
  final int id;
  final int? rank;
  final bool tied, couldLead;
  final String source, quantity, unit, price, basis, gross, known;
  final String? net, perMaund, maximum, percent;
  final Map<String, String?> costs;
}

class Comparison {
  Comparison.fromJson(Map<String, dynamic> r)
    : title = r['title'],
      eligible = List<int>.from(r['eligible_ids'] as List),
      complete = (r['complete'] as List)
          .cast<Map<String, dynamic>>()
          .map(ComparedOffer.fromJson)
          .toList(),
      incomplete = (r['incomplete'] as List)
          .cast<Map<String, dynamic>>()
          .map(ComparedOffer.fromJson)
          .toList();
  final String title;
  final List<int> eligible;
  final List<ComparedOffer> complete, incomplete;
}

class ComparisonRepository {
  ComparisonRepository(this.api);
  final ApiClient api;
  Future<Comparison> read(int listing, Set<int>? ids) async {
    final query = <String, String>{};
    if (ids != null) {
      var index = 0;
      for (final id in ids) {
        query['ids[${index++}]'] = '$id';
      }
    }
    return Comparison.fromJson(
      await api.send(
        'GET',
        '/marketplace/listings/$listing/comparison',
        authenticated: true,
        query: query,
      ) as Map<String, dynamic>,
    );
  }
}
