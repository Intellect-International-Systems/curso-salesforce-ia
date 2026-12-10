/**
 * Devuelve, por cuenta, su oportunidad ganada de mayor monto.
 *
 * Reglas:
 * - Solo cuentan oportunidades con IsWon = true y Amount != null.
 * - Empate de monto: gana la de CloseDate más reciente (luego CreatedDate DESC e Id para ser determinista).
 * - Las cuentas sin oportunidades ganadas con monto no aparecen en el resultado.
 *
 * Seguridad: with sharing y consulta WITH USER_MODE. Lanza System.QueryException
 * si el usuario en curso no tiene acceso de lectura a Opportunity o a sus campos.
 *
 * Generado por IA: requiere revisión humana.
 */
public with sharing class AccountTopWonOppService {
  /**
   * @param accountIds Ids de cuentas (hasta 200). Se ignoran nulos y duplicados.
   * @return Mapa Id de cuenta -> oportunidad ganada de mayor monto. Nunca null.
   */
  public static Map<Id, Opportunity> getTopWonByAccount(List<Id> accountIds) {
    Map<Id, Opportunity> result = new Map<Id, Opportunity>();
    if (accountIds == null || accountIds.isEmpty()) {
      return result;
    }

    Set<Id> ids = new Set<Id>(accountIds);
    ids.remove(null);
    if (ids.isEmpty()) {
      return result;
    }

    for (Account acc : [
      SELECT
        Id,
        (
          SELECT Id, Name, Amount, CloseDate, AccountId
          FROM Opportunities
          WHERE IsWon = TRUE AND Amount != NULL
          ORDER BY Amount DESC, CloseDate DESC, CreatedDate DESC, Id
          LIMIT 1
        )
      FROM Account
      WHERE Id IN :ids
      WITH USER_MODE
    ]) {
      if (!acc.Opportunities.isEmpty()) {
        result.put(acc.Id, acc.Opportunities[0]);
      }
    }
    return result;
  }
}
