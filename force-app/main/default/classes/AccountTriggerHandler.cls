/**
 * Handler del trigger de Account sobre el framework TriggerHandler
 * (kevinohara80/sfdc-trigger-framework). El framework detecta el contexto y
 * llama al método sobrescrito; aquí solo se filtran registros y se delega al servicio.
 * Bypass: TriggerHandler.bypass('AccountTriggerHandler').
 *
 * Variables de contexto disponibles por evento:
 *   before insert : newAccounts                     (editables, sin Id)
 *   before update : newAccounts, newMap, oldAccounts, oldMap (newAccounts editables)
 *   before delete : oldAccounts, oldMap             (solo lectura; addError para bloquear)
 *   after insert  : newAccounts, newMap             (solo lectura, ya con Id)
 *   after update  : newAccounts, newMap, oldAccounts, oldMap (solo lectura)
 *   after delete  : oldAccounts, oldMap             (solo lectura)
 *   after undelete: newAccounts, newMap             (solo lectura)
 * Generado por IA: requiere revisión humana.
 */
public with sharing class AccountTriggerHandler extends TriggerHandler {
  private List<Account> newAccounts;
  private Map<Id, Account> newMap;
  private List<Account> oldAccounts;
  private Map<Id, Account> oldMap;

  public AccountTriggerHandler() {
    super();
    this.newAccounts = (List<Account>) Trigger.new;
    this.newMap = (Map<Id, Account>) Trigger.newMap;
    this.oldAccounts = (List<Account>) Trigger.old;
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

  protected override void beforeDelete() {
    // Sin lógica por ahora. Disponible: oldAccounts, oldMap.
  }

  protected override void afterInsert() {
    // Sin lógica por ahora. Disponible: newAccounts, newMap.
  }

  protected override void afterUpdate() {
    // Solo las cuentas cuyo Tier__c cambió.
    Set<Id> tierChanged = new Set<Id>();
    for (Account acc : newAccounts) {
      if (acc.Tier__c != oldMap.get(acc.Id).Tier__c) {
        tierChanged.add(acc.Id);
      }
    }
    if (!tierChanged.isEmpty()) {
      AccountTierService.propagateTierToOpenCases(tierChanged);
    }
  }

  protected override void afterDelete() {
    // Sin lógica por ahora. Disponible: oldAccounts, oldMap.
  }

  protected override void afterUndelete() {
    // Sin lógica por ahora. Disponible: newAccounts, newMap.
  }
}
