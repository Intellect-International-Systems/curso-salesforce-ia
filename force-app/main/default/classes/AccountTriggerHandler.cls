/**
 * Handler del trigger de Account: decide qué registros pasan al servicio
 * según el contexto del trigger.
 * Generado por IA: requiere revisión humana.
 */
public with sharing class AccountTriggerHandler {
  public void run() {
    if (!Trigger.isExecuting || !Trigger.isBefore) {
      return;
    }
    if (Trigger.isInsert) {
      onBeforeInsert((List<Account>) Trigger.new);
    } else if (Trigger.isUpdate) {
      onBeforeUpdate(
        (List<Account>) Trigger.new,
        (Map<Id, Account>) Trigger.oldMap
      );
    }
  }

  private void onBeforeInsert(List<Account> newAccounts) {
    AccountRatingService.applyHotRating(newAccounts);
  }

  private void onBeforeUpdate(
    List<Account> newAccounts,
    Map<Id, Account> oldMap
  ) {
    // Solo se evalúan las cuentas cuyo AnnualRevenue cambió.
    List<Account> revenueChanged = new List<Account>();
    for (Account acc : newAccounts) {
      if (acc.AnnualRevenue != oldMap.get(acc.Id).AnnualRevenue) {
        revenueChanged.add(acc);
      }
    }
    if (!revenueChanged.isEmpty()) {
      AccountRatingService.applyHotRating(revenueChanged);
    }
  }
}
