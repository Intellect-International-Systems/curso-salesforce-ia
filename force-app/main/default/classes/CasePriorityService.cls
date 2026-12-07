/**
 * Asigna Case.Priority según el Tier__c de la cuenta, usando Tier_Priority__mdt
 * (Tier__c -> Priority__c). Si el caso no tiene cuenta, la cuenta no tiene tier
 * o el tier no tiene mapeo, Priority no se modifica.
 * Pensado para contexto before: modifica los registros en memoria, sin DML.
 * SOQL en modo sistema a propósito: la regla debe aplicarse aunque el usuario
 * no tenga FLS sobre Account.Tier__c; with sharing mantiene la visibilidad de registros.
 * Generado por IA: requiere revisión humana.
 */
public with sharing class CasePriorityService {
  public static void applyTierPriority(List<Case> cases) {
    if (cases == null || cases.isEmpty()) {
      return;
    }
    Set<Id> accountIds = new Set<Id>();
    for (Case c : cases) {
      if (c.AccountId != null) {
        accountIds.add(c.AccountId);
      }
    }
    if (accountIds.isEmpty()) {
      return;
    }
    Map<String, String> priorityByTier = getPriorityByTier();
    if (priorityByTier.isEmpty()) {
      return;
    }

    Map<Id, Account> accounts = new Map<Id, Account>(
      [SELECT Id, Tier__c FROM Account WHERE Id IN :accountIds]
    );

    for (Case c : cases) {
      Account acc = accounts.get(c.AccountId);
      if (acc == null) {
        continue;
      }
      String priority = resolvePriority(acc.Tier__c, priorityByTier);
      if (priority != null && c.Priority != priority) {
        c.Priority = priority;
      }
    }
  }

  /** Mapa Tier__c -> Priority__c leído con getAll() (sin SOQL). */
  @TestVisible
  private static Map<String, String> getPriorityByTier() {
    Map<String, String> priorityByTier = new Map<String, String>();
    for (Tier_Priority__mdt mapping : Tier_Priority__mdt.getAll().values()) {
      if (
        String.isNotBlank(mapping.Tier__c) &&
        String.isNotBlank(mapping.Priority__c)
      ) {
        priorityByTier.put(mapping.Tier__c, mapping.Priority__c);
      }
    }
    return priorityByTier;
  }

  /** Prioridad para un tier, o null si no hay tier o no hay mapeo. */
  @TestVisible
  private static String resolvePriority(
    String tier,
    Map<String, String> priorityByTier
  ) {
    if (String.isBlank(tier) || priorityByTier == null) {
      return null;
    }
    return priorityByTier.get(tier);
  }
}
