/**
 * Handler del trigger de Case sobre el framework TriggerHandler.
 * Filtra los casos relevantes por contexto y delega en CasePriorityService.
 * Bypass: TriggerHandler.bypass('CaseTriggerHandler').
 * Generado por IA: requiere revisión humana.
 */
public with sharing class CaseTriggerHandler extends TriggerHandler {
  private List<Case> newCases;
  private Map<Id, Case> oldMap;

  public CaseTriggerHandler() {
    super();
    this.newCases = (List<Case>) Trigger.new;
    this.oldMap = (Map<Id, Case>) Trigger.oldMap;
  }

  protected override void beforeInsert() {
    List<Case> withAccount = new List<Case>();
    for (Case c : newCases) {
      if (c.AccountId != null) {
        withAccount.add(c);
      }
    }
    if (!withAccount.isEmpty()) {
      CasePriorityService.applyTierPriority(withAccount);
    }
  }

  protected override void beforeUpdate() {
    // Solo los casos cuya cuenta cambió a otra cuenta (no a vacío).
    List<Case> accountChanged = new List<Case>();
    for (Case c : newCases) {
      if (c.AccountId != null && c.AccountId != oldMap.get(c.Id).AccountId) {
        accountChanged.add(c);
      }
    }
    if (!accountChanged.isEmpty()) {
      CasePriorityService.applyTierPriority(accountChanged);
    }
  }
}
