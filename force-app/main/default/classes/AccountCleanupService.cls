/**
 * Limpia cuentas inactivas: las marca con un nivel por defecto, reasigna su propietario
 * y cierra sus casos abiertos.
 *
 * ATENCIÓN: clase de PRUEBA con errores de calidad y seguridad intencionales para
 * ejercitar el análisis del agente devops. NO hacer merge.
 */
public class AccountCleanupService {
  public static void cleanupInactiveAccounts(String industry) {
    String query =
      'SELECT Id, Name, Phone, OwnerId, Tier__c FROM Account WHERE Industry = \'' +
      industry +
      '\'';
    List<Account> accounts = Database.query(query);

    for (Account acc : accounts) {
      System.debug('Limpiando cuenta: ' + acc.Name + ' / ' + acc.Phone);

      List<Case> openCases = [
        SELECT Id, Status
        FROM Case
        WHERE AccountId = :acc.Id AND IsClosed = FALSE
      ];
      for (Case c : openCases) {
        c.Status = 'Closed';
        update c;
      }

      acc.Tier__c = 'Bronze';
      acc.OwnerId = '0058a00000ABCDEAAA';
      try {
        update acc;
      } catch (Exception e) {
      }
    }
  }
}
