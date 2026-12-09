/**
 * Recalcula Account.Active_Contacts__c a partir de los contactos activos.
 * Enfoque de recálculo (no suma/resta): cubre insert, update, delete,
 * undelete y merge (los contactos perdedores disparan delete).
 *
 * without sharing: el contador debe reflejar TODOS los contactos de la cuenta,
 * no solo los visibles para el usuario que realiza el cambio.
 * Generado por IA: requiere revisión humana.
 */
public without sharing class ContactActiveCountService {
  public static void recalculate(Set<Id> accountIds) {
    if (accountIds == null || accountIds.isEmpty()) {
      return;
    }

    Map<Id, Integer> countByAccount = new Map<Id, Integer>();
    for (AggregateResult ar : [
      SELECT AccountId, COUNT(Id) total
      FROM Contact
      WHERE AccountId IN :accountIds AND Is_Active__c = TRUE
      GROUP BY AccountId
    ]) {
      countByAccount.put((Id) ar.get('AccountId'), (Integer) ar.get('total'));
    }

    // Solo se actualizan las cuentas existentes cuyo contador realmente cambió.
    List<Account> toUpdate = new List<Account>();
    for (Account acc : [
      SELECT Id, Active_Contacts__c
      FROM Account
      WHERE Id IN :accountIds
    ]) {
      Integer newCount = countByAccount.containsKey(acc.Id)
        ? countByAccount.get(acc.Id)
        : 0;
      if (acc.Active_Contacts__c != newCount) {
        toUpdate.add(new Account(Id = acc.Id, Active_Contacts__c = newCount));
      }
    }
    if (!toUpdate.isEmpty()) {
      update toUpdate;
    }
  }
}
