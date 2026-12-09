// Datos para la sesión de debugging: cuenta Bronze con un caso abierto en Low.
// Ejecutar: sf apex run --file scripts/apex/debug-tier-setup.apex
// Generado por IA: requiere revisión humana.
Account acc = new Account(Name = 'DEMO Debug Tier', Tier__c = 'Bronze');
insert acc;
Case c = new Case(Subject = 'DEMO caso abierto', AccountId = acc.Id, Status = 'New');
insert c;
System.debug('Cuenta: ' + acc.Id + ' | Caso: ' + c.Id + ' | Prioridad: ' +
  [SELECT Priority FROM Case WHERE Id = :c.Id].Priority);
