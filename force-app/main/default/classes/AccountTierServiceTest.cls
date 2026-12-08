/**
 * Tests de AccountTierService.
 * Incluye tests de integración vía AccountTrigger con casos reales (insert + SOQL)
 * que cubren KAN-1: cambiar el Tier de una cuenta con casos abiertos.
 * Las prioridades esperadas se leen de Tier_Priority__mdt (no se fijan en código).
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountTierServiceTest {
  private static String priorityFor(String tier) {
    return CasePriorityService.getPriorityByTier().get(tier);
  }

  private static String closedStatus() {
    return [SELECT ApiName FROM CaseStatus WHERE IsClosed = TRUE LIMIT 1]
    .ApiName;
  }

  /** KAN-1: cuenta Bronze con caso abierto → Gold. Debe guardar y repriorizar. */
  @IsTest
  static void cambioDeTierActualizaCasoAbierto() {
    Account acc = new Account(Name = 'KAN-1', Tier__c = 'Bronze');
    insert acc;
    Case c = new Case(Subject = 'Abierto', AccountId = acc.Id, Status = 'New');
    insert c;
    Assert.areEqual(
      priorityFor('Bronze'),
      [SELECT Priority FROM Case WHERE Id = :c.Id].Priority,
      'Precondición: el caso nace con la prioridad de Bronze'
    );

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Test.stopTest();

    Assert.areEqual(
      'Gold',
      [SELECT Tier__c FROM Account WHERE Id = :acc.Id].Tier__c,
      'La cuenta debe guardarse con Tier Gold'
    );
    Assert.areEqual(
      priorityFor('Gold'),
      [SELECT Priority FROM Case WHERE Id = :c.Id].Priority,
      'El caso abierto debe pasar a la prioridad de Gold'
    );
  }

  @IsTest
  static void casoCerradoNoSeModifica() {
    Account acc = new Account(Name = 'Con cerrado', Tier__c = 'Bronze');
    insert acc;
    Case abierto = new Case(
      Subject = 'Abierto',
      AccountId = acc.Id,
      Status = 'New'
    );
    Case cerrado = new Case(
      Subject = 'Cerrado',
      AccountId = acc.Id,
      Status = closedStatus()
    );
    insert new List<Case>{ abierto, cerrado };

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Test.stopTest();

    Assert.areEqual(
      priorityFor('Gold'),
      [SELECT Priority FROM Case WHERE Id = :abierto.Id].Priority,
      'El caso abierto debe pasar a la prioridad de Gold'
    );
    Assert.areEqual(
      priorityFor('Bronze'),
      [SELECT Priority FROM Case WHERE Id = :cerrado.Id].Priority,
      'El caso cerrado conserva su prioridad'
    );
  }

  @IsTest
  static void cambioDeOtroCampoNoTocaCasos() {
    Account acc = new Account(Name = 'Otro campo', Tier__c = 'Gold');
    insert acc;
    Case c = new Case(Subject = 'Abierto', AccountId = acc.Id, Status = 'New');
    insert c;
    // Prioridad manual distinta a la del tier: no debe recalcularse.
    update new Case(Id = c.Id, Priority = priorityFor('Bronze'));

    Test.startTest();
    update new Account(Id = acc.Id, Name = 'Otro campo editado');
    Test.stopTest();

    Assert.areEqual(
      priorityFor('Bronze'),
      [SELECT Priority FROM Case WHERE Id = :c.Id].Priority,
      'Si el Tier no cambió, la prioridad del caso no se toca'
    );
  }

  @IsTest
  static void tierSinMapeoNoCambiaPrioridad() {
    Account acc = new Account(Name = 'Sin tier', Tier__c = 'Bronze');
    insert acc;
    Case c = new Case(Subject = 'Abierto', AccountId = acc.Id, Status = 'New');
    insert c;

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = null);
    Test.stopTest();

    Assert.isNull(
      [SELECT Tier__c FROM Account WHERE Id = :acc.Id].Tier__c,
      'La cuenta debe guardarse sin Tier'
    );
    Assert.areEqual(
      priorityFor('Bronze'),
      [SELECT Priority FROM Case WHERE Id = :c.Id].Priority,
      'Sin Tier no hay mapeo: el caso conserva su prioridad'
    );
  }

  @IsTest
  static void bulk200Cuentas() {
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < 200; i++) {
      accounts.add(new Account(Name = 'Bulk ' + i, Tier__c = 'Bronze'));
    }
    insert accounts;
    List<Case> cases = new List<Case>();
    for (Account acc : accounts) {
      cases.add(new Case(Subject = 'Bulk', AccountId = acc.Id, Status = 'New'));
    }
    insert cases;
    for (Account acc : accounts) {
      acc.Tier__c = 'Gold';
    }

    Test.startTest();
    update accounts;
    Test.stopTest();

    Integer enGold = [
      SELECT COUNT()
      FROM Case
      WHERE Id IN :cases AND Priority = :priorityFor('Gold')
    ];
    Assert.areEqual(
      200,
      enGold,
      'Los 200 casos abiertos deben pasar a la prioridad de Gold'
    );
  }

  @IsTest
  static void casoYaConPrioridadCorrectaNoSeActualiza() {
    Account acc = new Account(Name = 'Ya correcto', Tier__c = 'Gold');
    insert acc;
    Case c = new Case(Subject = 'Abierto', AccountId = acc.Id, Status = 'New');
    insert c;
    // Mismo SELECT que usa el servicio: debe traer AccountId.
    List<Case> openCases = [
      SELECT Id, AccountId, Priority
      FROM Case
      WHERE AccountId = :acc.Id AND IsClosed = FALSE
    ];

    Test.startTest();
    List<Case> changed = AccountTierService.casesWithNewPriority(openCases);
    Test.stopTest();

    Assert.isTrue(
      changed.isEmpty(),
      'Un caso que ya tiene la prioridad del Tier no se incluye en el update'
    );
    Assert.areEqual(
      priorityFor('Gold'),
      [SELECT Priority FROM Case WHERE Id = :c.Id].Priority,
      'La prioridad se mantiene en la de Gold'
    );
  }

  @IsTest
  static void cambioDeTierSinCasosNoFalla() {
    Account acc = new Account(Name = 'Sin casos', Tier__c = 'Bronze');
    insert acc;

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Test.stopTest();

    Assert.areEqual(
      'Gold',
      [SELECT Tier__c FROM Account WHERE Id = :acc.Id].Tier__c,
      'El tier debe quedar en Gold'
    );
  }

  @IsTest
  static void devuelveSoloLosCasosQueCambian() {
    Account gold = new Account(Name = 'Gold', Tier__c = 'Gold');
    insert gold;
    String high = CasePriorityService.getPriorityByTier().get('Gold');
    Id fakeId1 = '500000000000001';
    Id fakeId2 = '500000000000002';
    List<Case> cases = new List<Case>{
      new Case(Id = fakeId1, AccountId = gold.Id, Priority = 'Low'),
      new Case(Id = fakeId2, AccountId = gold.Id, Priority = high)
    };

    Test.startTest();
    List<Case> changed = AccountTierService.casesWithNewPriority(cases);
    Test.stopTest();

    Assert.areEqual(
      1,
      changed.size(),
      'Solo cambia el caso que no estaba en ' + high
    );
    Assert.areEqual(
      fakeId1,
      changed[0].Id,
      'Debe ser el caso que estaba en Low'
    );
    Assert.areEqual(high, changed[0].Priority, 'Gold debe llevar a ' + high);
  }

  @IsTest
  static void listaVaciaNoDevuelveNada() {
    Test.startTest();
    List<Case> fromEmpty = AccountTierService.casesWithNewPriority(
      new List<Case>()
    );
    List<Case> fromNull = AccountTierService.casesWithNewPriority(null);
    AccountTierService.propagateTierToOpenCases(null);
    Test.stopTest();

    Assert.isTrue(fromEmpty.isEmpty(), 'Lista vacía: sin cambios');
    Assert.isTrue(fromNull.isEmpty(), 'Null: sin cambios');
  }
}
