/**
 * Propaga el cambio de Account.Tier__c a la prioridad de los casos abiertos.
 * Reutiliza CasePriorityService (Tier_Priority__mdt) y solo actualiza los casos
 * cuya prioridad cambió. Se llama en contexto after update.
 *
 * ⚠ DEMO DE DEBUGGING: contiene un bug intencional para la sesión de clase.
 * NO fusionar a main tal cual. Ver docs/sesion-debugging-ia.md.
 * Generado por IA: requiere revisión humana.
 */
public with sharing class AccountTierService {
  public static void propagateTierToOpenCases(Set<Id> accountIds) {
    if (accountIds == null || accountIds.isEmpty()) {
      return;
    }
    List<Case> openCases = [
      SELECT Id, AccountId, Priority
      FROM Case
      WHERE AccountId IN :accountIds AND IsClosed = FALSE
    ];
    List<Case> toUpdate = casesWithNewPriority(openCases);
    if (!toUpdate.isEmpty()) {
      update toUpdate;
    }
  }

  /** Aplica la prioridad por tier y devuelve solo los casos que cambiaron. */
  @TestVisible
  private static List<Case> casesWithNewPriority(List<Case> cases) {
    List<Case> changed = new List<Case>();
    if (cases == null || cases.isEmpty()) {
      return changed;
    }
    Map<Id, String> priorityBefore = new Map<Id, String>();
    for (Case c : cases) {
      priorityBefore.put(c.Id, c.Priority);
    }

    CasePriorityService.applyTierPriority(cases);

    for (Case c : cases) {
      if (c.Priority != priorityBefore.get(c.Id)) {
        changed.add(new Case(Id = c.Id, Priority = c.Priority));
      }
    }
    return changed;
  }
}
