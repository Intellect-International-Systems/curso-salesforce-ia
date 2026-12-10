/**
 * Devuelve, por cada cuenta recibida, el monto total de sus oportunidades
 * ganadas (IsWon = true). Las cuentas sin oportunidades ganadas, o que no
 * existen, se devuelven con 0; Amount null cuenta como 0.
 * Pensado para lotes de hasta 200 cuentas: un solo SOQL agregado.
 *
 * without sharing: el total debe reflejar TODAS las oportunidades de la cuenta,
 * no solo las visibles para el usuario; lo consume un proceso por lotes.
 * Generado por IA: requiere revisión humana.
 */
public without sharing class AccountWonOpportunityService {
  public static Map<Id, Decimal> getWonAmountByAccount(List<Id> accountIds) {
    Map<Id, Decimal> result = new Map<Id, Decimal>();
    if (accountIds == null || accountIds.isEmpty()) {
      return result;
    }

    // Se ignoran nulos y se deduplica; todos arrancan en 0.
    Set<Id> uniqueIds = new Set<Id>();
    for (Id accountId : accountIds) {
      if (accountId != null) {
        uniqueIds.add(accountId);
        result.put(accountId, 0);
      }
    }
    if (uniqueIds.isEmpty()) {
      return result;
    }

    for (AggregateResult ar : [
      SELECT AccountId, SUM(Amount) total
      FROM Opportunity
      WHERE IsWon = TRUE AND AccountId IN :uniqueIds
      GROUP BY AccountId
    ]) {
      Decimal total = (Decimal) ar.get('total');
      result.put((Id) ar.get('AccountId'), total == null ? 0 : total);
    }
    return result;
  }
}
