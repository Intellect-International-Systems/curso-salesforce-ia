/**
 * Tests de AccountTierService.
 *
 * ⚠ DEMO DE DEBUGGING: tests INCOMPLETOS a propósito. La lógica se prueba con
 * casos armados en memoria (con AccountId) y el trigger solo con cuentas sin
 * casos, por eso pasan y dan cobertura pero no detectan el bug de la SOQL.
 * En la clase se agrega el caso "cuenta con caso abierto" como parte del fix.
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountTierServiceTest {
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

  // ---- KAN-1: camino real por el trigger con casos insertados y releídos por SOQL ----

  private static Map<String, String> priorityByTier() {
    return CasePriorityService.getPriorityByTier();
  }

  private static Case openCase(Id accountId) {
    return new Case(AccountId = accountId, Subject = 'KAN-1', Status = 'New');
  }

  private static String priorityOf(Id caseId) {
    return [SELECT Priority FROM Case WHERE Id = :caseId].Priority;
  }

  @IsTest
  static void cambioDeTierActualizaPrioridadDelCasoAbierto() {
    Account acc = new Account(Name = 'KAN-1 Bronze', Tier__c = 'Bronze');
    insert acc;
    Case c = openCase(acc.Id);
    insert c;
    Assert.areEqual(
      priorityByTier().get('Bronze'),
      priorityOf(c.Id),
      'Precondición: el caso nace con la prioridad de Bronze'
    );

    Test.startTest();
    Database.SaveResult result = Database.update(
      new Account(Id = acc.Id, Tier__c = 'Gold'),
      false
    );
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'La cuenta debe guardarse sin error: ' + result.getErrors()
    );
    Assert.areEqual(
      'Gold',
      [SELECT Tier__c FROM Account WHERE Id = :acc.Id].Tier__c,
      'El tier debe quedar en Gold'
    );
    Assert.areEqual(
      priorityByTier().get('Gold'),
      priorityOf(c.Id),
      'El caso abierto debe tomar la prioridad de Gold'
    );
  }

  @IsTest
  static void cambioDeTierMasivo200Casos() {
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < 200; i++) {
      accounts.add(new Account(Name = 'KAN-1 Bulk ' + i, Tier__c = 'Bronze'));
    }
    insert accounts;
    List<Case> cases = new List<Case>();
    for (Account acc : accounts) {
      cases.add(openCase(acc.Id));
    }
    insert cases;

    List<Account> toSilver = new List<Account>();
    for (Account acc : accounts) {
      toSilver.add(new Account(Id = acc.Id, Tier__c = 'Silver'));
    }

    Test.startTest();
    update toSilver;
    Test.stopTest();

    String silver = priorityByTier().get('Silver');
    Integer inSilver = [
      SELECT COUNT()
      FROM Case
      WHERE Id IN :cases AND Priority = :silver
    ];
    Assert.areEqual(
      200,
      inSilver,
      'Los 200 casos abiertos deben quedar en ' + silver
    );
  }

  @IsTest
  static void casoCerradoNoCambia() {
    Account acc = new Account(Name = 'KAN-1 Cerrado', Tier__c = 'Bronze');
    insert acc;
    Case closed = new Case(
      AccountId = acc.Id,
      Subject = 'KAN-1 cerrado',
      Status = 'Closed'
    );
    insert closed;
    String before = priorityOf(closed.Id);

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Test.stopTest();

    Assert.areEqual(
      before,
      priorityOf(closed.Id),
      'Un caso cerrado no debe cambiar de prioridad'
    );
  }

  @IsTest
  static void sinCambioDeTierNoActualizaCasos() {
    Account acc = new Account(Name = 'KAN-1 Sin cambio', Tier__c = 'Bronze');
    insert acc;
    Case c = openCase(acc.Id);
    insert c;
    String before = priorityOf(c.Id);

    Test.startTest();
    update new Account(Id = acc.Id, Description = 'Otro campo');
    Integer dmlStatements = Limits.getDmlStatements();
    Test.stopTest();

    Assert.areEqual(
      1,
      dmlStatements,
      'Solo el update de la cuenta: no debe haber DML sobre casos'
    );
    Assert.areEqual(before, priorityOf(c.Id), 'El caso conserva su prioridad');
  }

  @IsTest
  static void casoYaEnPrioridadCorrectaNoSeActualiza() {
    String gold = priorityByTier().get('Gold');
    Account acc = new Account(Name = 'KAN-1 Ya alineado', Tier__c = 'Bronze');
    insert acc;
    Case c = openCase(acc.Id);
    insert c;
    // El before update de Case solo actúa si cambia AccountId: la prioridad se conserva.
    update new Case(Id = c.Id, Priority = gold);
    Assert.areEqual(gold, priorityOf(c.Id), 'Precondición: caso ya en ' + gold);

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Integer dmlStatements = Limits.getDmlStatements();
    Test.stopTest();

    Assert.areEqual(
      1,
      dmlStatements,
      'El caso ya tenía la prioridad correcta: no debe actualizarse'
    );
    Assert.areEqual(gold, priorityOf(c.Id), 'El caso sigue en ' + gold);
  }

  @IsTest
  static void tierSinMapeoNoModificaPrioridad() {
    Account acc = new Account(Name = 'KAN-1 Sin tier', Tier__c = 'Bronze');
    insert acc;
    Case c = openCase(acc.Id);
    insert c;
    String before = priorityOf(c.Id);

    Test.startTest();
    Database.SaveResult result = Database.update(
      new Account(Id = acc.Id, Tier__c = null),
      false
    );
    Test.stopTest();

    Assert.isTrue(
      result.isSuccess(),
      'La cuenta debe guardarse con el tier vacío: ' + result.getErrors()
    );
    Assert.areEqual(
      before,
      priorityOf(c.Id),
      'Sin tier no hay mapeo: el caso conserva su prioridad'
    );
  }
}
