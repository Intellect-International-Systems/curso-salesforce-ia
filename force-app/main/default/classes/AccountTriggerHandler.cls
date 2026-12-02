/**
 * Handler del trigger de Account sobre el framework TriggerHandler
 * (kevinohara80/sfdc-trigger-framework). El framework detecta el contexto y
 * llama al método sobrescrito; aquí solo se filtran registros y se delega al servicio.
 * Bypass: TriggerHandler.bypass('AccountTriggerHandler').
 * Generado por IA: requiere revisión humana.
 */
public with sharing class AccountTriggerHandler extends TriggerHandler {
  private List<Account> newAccounts;
  private Map<Id, Account> oldMap;

  public AccountTriggerHandler() {
    super();
    this.newAccounts = (List<Account>) Trigger.new;
    this.oldMap = (Map<Id, Account>) Trigger.oldMap;
  }

  protected override void beforeInsert() {
    AccountRatingService.applyHotRating(newAccounts);
  }

  protected override void beforeUpdate() {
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
