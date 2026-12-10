/**
 * Handler del trigger de Contact sobre el framework TriggerHandler.
 * Recolecta las cuentas afectadas por cambios en contactos y delega el
 * recálculo de Account.Active_Contacts__c en ContactActiveCountService.
 * Bypass: TriggerHandler.bypass('ContactTriggerHandler').
 * Generado por IA: requiere revisión humana.
 */
public with sharing class ContactTriggerHandler extends TriggerHandler {
  private List<Contact> newContacts;
  private List<Contact> oldContacts;
  private Map<Id, Contact> oldMap;

  public ContactTriggerHandler() {
    super();
    this.newContacts = (List<Contact>) Trigger.new;
    this.oldContacts = (List<Contact>) Trigger.old;
    this.oldMap = (Map<Id, Contact>) Trigger.oldMap;
  }

  protected override void afterInsert() {
    recalculate(collectAccountIds(newContacts));
  }

  protected override void afterUpdate() {
    Set<Id> accountIds = new Set<Id>();
    for (Contact con : newContacts) {
      Contact oldCon = oldMap.get(con.Id);
      Boolean accountChanged = con.AccountId != oldCon.AccountId;
      if (accountChanged || con.Is_Active__c != oldCon.Is_Active__c) {
        addIfNotNull(accountIds, con.AccountId);
        if (accountChanged) {
          addIfNotNull(accountIds, oldCon.AccountId);
        }
      }
    }
    recalculate(accountIds);
  }

  protected override void afterDelete() {
    recalculate(collectAccountIds(oldContacts));
  }

  protected override void afterUndelete() {
    recalculate(collectAccountIds(newContacts));
  }

  private Set<Id> collectAccountIds(List<Contact> contacts) {
    Set<Id> accountIds = new Set<Id>();
    for (Contact con : contacts) {
      addIfNotNull(accountIds, con.AccountId);
    }
    return accountIds;
  }

  private void addIfNotNull(Set<Id> ids, Id value) {
    if (value != null) {
      ids.add(value);
    }
  }

  private void recalculate(Set<Id> accountIds) {
    if (!accountIds.isEmpty()) {
      ContactActiveCountService.recalculate(accountIds);
    }
  }
}
