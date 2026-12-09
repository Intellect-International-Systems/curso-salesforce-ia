// Reproduce el bug: cambia la cuenta DEMO de Bronze a Gold.
// Ejecutar: sf apex run --file scripts/apex/debug-tier-reproduce.apex
// Generado por IA: requiere revisión humana.
Account acc = [SELECT Id, Tier__c FROM Account WHERE Name = 'DEMO Debug Tier' ORDER BY CreatedDate DESC LIMIT 1];
acc.Tier__c = 'Gold';
update acc;
System.debug('Prioridad del caso: ' +
  [SELECT Priority FROM Case WHERE AccountId = :acc.Id LIMIT 1].Priority);
