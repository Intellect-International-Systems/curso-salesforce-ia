/**
 * Tests de AccountTierService.
 * Los casos de KAN-1 pasan por el trigger de Account con casos reales
 * (insert + SOQL), no armados en memoria. Las prioridades esperadas se leen
 * de Tier_Priority__mdt con CasePriorityService.getPriorityByTier().
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountTierServiceTest {
  private static final String STATUS_OPEN = 'New';
  private static final String STATUS_CLOSED = 'Closed';

  private static Map<String, String> priorityByTier() {
    Map<String, String> priorities = CasePriorityService.getPriorityByTier();
    Assert.isNotNull(priorities.get('Bronze'), 'Falta el mapeo Bronze');
    Assert.isNotNull(priorities.get('Gold'), 'Falta el mapeo Gold');
    Assert.areNotEqual(
      priorities.get('Bronze'),
      priorities.get('Gold'),
      'Bronze y Gold deben tener prioridades distintas para probar el cambio'
    );
    return priorities;
  }

  private static Case newCase(Id accountId, String status, String priority) {
    return new Case(
      AccountId = accountId,
      Subject = 'Caso KAN-1',
      Status = status,
      Priority = priority
    );
  }

  private static String priorityOf(Id caseId) {
    return [SELECT Priority FROM Case WHERE Id = :caseId].Priority;
  }

  @IsTest
  static void cuentaConCasoAbiertoActualizaPrioridad() {
    Map<String, String> priorities = priorityByTier();
    Account acc = new Account(Name = 'KAN-1', Tier__c = 'Bronze');
    insert acc;
    Case openCase = newCase(acc.Id, STATUS_OPEN, priorities.get('Bronze'));
    insert openCase;

    Exception thrown;
    Test.startTest();
    try {
      update new Account(Id = acc.Id, Tier__c = 'Gold');
    } catch (Exception e) {
      thrown = e;
    }
    Test.stopTest();

    Assert.isNull(
      thrown,
      'Cambiar el tier con un caso abierto no debe fallar: ' + thrown
    );
    Assert.areEqual(
      'Gold',
      [SELECT Tier__c FROM Account WHERE Id = :acc.Id].Tier__c,
      'La cuenta debe guardarse en Gold'
    );
    Assert.areEqual(
      priorities.get('Gold'),
      priorityOf(openCase.Id),
      'El caso abierto debe tomar la prioridad de Gold'
    );
  }

  @IsTest
  static void cambioMasivoDeTier200Casos() {
    Map<String, String> priorities = priorityByTier();
    List<Account> accounts = new List<Account>{
      new Account(Name = 'Masivo 1', Tier__c = 'Bronze'),
      new Account(Name = 'Masivo 2', Tier__c = 'Bronze')
    };
    insert accounts;
    List<Case> cases = new List<Case>();
    for (Account acc : accounts) {
      for (Integer i = 0; i < 100; i++) {
        cases.add(newCase(acc.Id, STATUS_OPEN, priorities.get('Bronze')));
      }
    }
    insert cases;

    Integer queriesUsed;
    Integer dmlUsed;
    Test.startTest();
    for (Account acc : accounts) {
      acc.Tier__c = 'Gold';
    }
    update accounts;
    queriesUsed = Limits.getQueries();
    dmlUsed = Limits.getDmlStatements();
    Test.stopTest();

    Assert.areEqual(
      200,
      [
        SELECT COUNT()
        FROM Case
        WHERE AccountId IN :accounts AND Priority = :priorities.get('Gold')
      ],
      'Los 200 casos abiertos deben quedar con la prioridad de Gold'
    );
    Assert.isTrue(
      queriesUsed < Limits.getLimitQueries(),
      'No debe agotar el límite de SOQL'
    );
    Assert.isTrue(
      dmlUsed < Limits.getLimitDmlStatements(),
      'No debe agotar el límite de DML'
    );
  }

  @IsTest
  static void casoCerradoNoCambia() {
    Map<String, String> priorities = priorityByTier();
    Account acc = new Account(Name = 'Con cerrado', Tier__c = 'Bronze');
    insert acc;
    Case openCase = newCase(acc.Id, STATUS_OPEN, priorities.get('Bronze'));
    Case closedCase = newCase(acc.Id, STATUS_CLOSED, priorities.get('Bronze'));
    insert new List<Case>{ openCase, closedCase };

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Test.stopTest();

    Assert.areEqual(
      priorities.get('Gold'),
      priorityOf(openCase.Id),
      'El caso abierto debe tomar la prioridad de Gold'
    );
    Assert.areEqual(
      priorities.get('Bronze'),
      priorityOf(closedCase.Id),
      'El caso cerrado debe conservar su prioridad'
    );
  }

  @IsTest
  static void soloCambianLosCasosDeCuentasConTierModificado() {
    Map<String, String> priorities = priorityByTier();
    Account changed = new Account(Name = 'Cambia tier', Tier__c = 'Bronze');
    Account renamed = new Account(Name = 'Solo nombre', Tier__c = 'Bronze');
    insert new List<Account>{ changed, renamed };
    Case changedCase = newCase(
      changed.Id,
      STATUS_OPEN,
      priorities.get('Bronze')
    );
    Case renamedCase = newCase(
      renamed.Id,
      STATUS_OPEN,
      priorities.get('Bronze')
    );
    insert new List<Case>{ changedCase, renamedCase };

    Test.startTest();
    update new List<Account>{
      new Account(Id = changed.Id, Tier__c = 'Gold'),
      new Account(Id = renamed.Id, Name = 'Solo nombre editado')
    };
    Test.stopTest();

    Assert.areEqual(
      priorities.get('Gold'),
      priorityOf(changedCase.Id),
      'El caso de la cuenta que cambió de tier debe tomar la prioridad de Gold'
    );
    Assert.areEqual(
      priorities.get('Bronze'),
      priorityOf(renamedCase.Id),
      'El caso de la cuenta que solo cambió el nombre no debe cambiar'
    );
  }

  @IsTest
  static void tierAVacioNoCambiaPrioridad() {
    Map<String, String> priorities = priorityByTier();
    Account acc = new Account(Name = 'Gold a vacío', Tier__c = 'Gold');
    insert acc;
    Case openCase = newCase(acc.Id, STATUS_OPEN, priorities.get('Gold'));
    insert openCase;

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = null);
    Test.stopTest();

    Assert.isNull(
      [SELECT Tier__c FROM Account WHERE Id = :acc.Id].Tier__c,
      'La cuenta debe quedar sin tier'
    );
    Assert.areEqual(
      priorities.get('Gold'),
      priorityOf(openCase.Id),
      'Sin tier no hay mapeo: el caso conserva su prioridad'
    );
  }

  @IsTest
  static void prioridadManualSeRespetaSiNoCambiaTier() {
    Map<String, String> priorities = priorityByTier();
    Account acc = new Account(Name = 'Manual', Tier__c = 'Bronze');
    insert acc;
    Case openCase = newCase(acc.Id, STATUS_OPEN, priorities.get('Bronze'));
    insert openCase;
    String manualPriority = priorities.get('Gold');
    update new Case(Id = openCase.Id, Priority = manualPriority);

    Test.startTest();
    update new Account(Id = acc.Id, Name = 'Manual editada');
    Test.stopTest();

    Assert.areEqual(
      manualPriority,
      priorityOf(openCase.Id),
      'Sin cambio de tier la prioridad manual se mantiene'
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
