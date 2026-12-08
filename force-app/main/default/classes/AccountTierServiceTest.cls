/**
 * Tests de AccountTierService.
 * Cubren el camino real trigger -> SOQL -> servicio con cuentas que tienen casos
 * (KAN-1) y la lógica en memoria de casesWithNewPriority.
 * Lee el CMDT real (sin SeeAllData): las prioridades esperadas salen del mapeo.
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountTierServiceTest {
  private static final Integer BULK_SIZE = 200;

  private static Map<String, String> mappings() {
    Map<String, String> priorityByTier = CasePriorityService.getPriorityByTier();
    for (String tier : new List<String>{ 'Gold', 'Silver', 'Bronze' }) {
      Assert.isTrue(
        priorityByTier.containsKey(tier),
        'Tier_Priority__mdt debe tener mapeo para ' + tier
      );
    }
    return priorityByTier;
  }

  /** Una prioridad válida distinta de la indicada. */
  private static String otherThan(String priority) {
    return priority == 'Low' ? 'High' : 'Low';
  }

  private static String closedStatus() {
    return [SELECT ApiName FROM CaseStatus WHERE IsClosed = TRUE LIMIT 1]
    .ApiName;
  }

  private static Case buildCase(Id accountId) {
    return new Case(Subject = 'Test', AccountId = accountId);
  }

  /** Fuerza la prioridad sin disparar la regla (AccountId no cambia). */
  private static void setPriority(Id caseId, String priority) {
    update new Case(Id = caseId, Priority = priority);
  }

  private static String priorityOf(Id caseId) {
    return [SELECT Priority FROM Case WHERE Id = :caseId].Priority;
  }

  @IsTest
  static void cambioDeTierActualizaCasoAbierto() {
    // Reproduce KAN-1: cuenta Bronze con caso abierto, cambio a Gold.
    Map<String, String> priorityByTier = mappings();
    Account acc = new Account(Name = 'KAN-1', Tier__c = 'Bronze');
    insert acc;
    Case c = buildCase(acc.Id);
    insert c;
    setPriority(c.Id, otherThan(priorityByTier.get('Gold')));

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Test.stopTest();

    Assert.areEqual(
      'Gold',
      [SELECT Tier__c FROM Account WHERE Id = :acc.Id].Tier__c,
      'La cuenta debe guardarse con el nuevo tier'
    );
    Assert.areEqual(
      priorityByTier.get('Gold'),
      priorityOf(c.Id),
      'El caso abierto debe tomar la prioridad de Gold'
    );
  }

  @IsTest
  static void cambioDeTierMasivo200Cuentas() {
    Map<String, String> priorityByTier = mappings();
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < BULK_SIZE; i++) {
      accounts.add(new Account(Name = 'Bulk ' + i, Tier__c = 'Bronze'));
    }
    insert accounts;
    List<Case> cases = new List<Case>();
    for (Account acc : accounts) {
      cases.add(buildCase(acc.Id));
    }
    insert cases;
    String startPriority = otherThan(priorityByTier.get('Gold'));
    for (Case c : cases) {
      c.Priority = startPriority;
    }
    update cases;
    for (Account acc : accounts) {
      acc.Tier__c = 'Gold';
    }

    Test.startTest();
    Integer queriesBefore = Limits.getQueries();
    update accounts;
    Integer queriesUsed = Limits.getQueries() - queriesBefore;
    Test.stopTest();

    Assert.isTrue(
      queriesUsed <= 5,
      'Las SOQL no deben crecer con el volumen; usadas: ' + queriesUsed
    );
    for (Case c : [SELECT Priority FROM Case WHERE Id IN :cases]) {
      Assert.areEqual(
        priorityByTier.get('Gold'),
        c.Priority,
        'Cada caso abierto debe tomar la prioridad de Gold'
      );
    }
  }

  @IsTest
  static void casoCerradoNoCambia() {
    Map<String, String> priorityByTier = mappings();
    Account acc = new Account(Name = 'Cerrado', Tier__c = 'Bronze');
    insert acc;
    Case closedCase = buildCase(acc.Id);
    closedCase.Status = closedStatus();
    insert closedCase;
    String before = otherThan(priorityByTier.get('Gold'));
    setPriority(closedCase.Id, before);

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Gold');
    Test.stopTest();

    Assert.areEqual(
      before,
      priorityOf(closedCase.Id),
      'Un caso cerrado no debe cambiar de prioridad'
    );
  }

  @IsTest
  static void cambioSinTierNoTocaCasos() {
    Map<String, String> priorityByTier = mappings();
    Account acc = new Account(Name = 'Gold', Tier__c = 'Gold');
    insert acc;
    Case c = buildCase(acc.Id);
    insert c;
    String manual = otherThan(priorityByTier.get('Gold'));
    setPriority(c.Id, manual);

    Test.startTest();
    update new Account(Id = acc.Id, Name = 'Gold renombrada');
    Test.stopTest();

    Assert.areEqual(
      manual,
      priorityOf(c.Id),
      'Si Tier__c no cambia, la prioridad manual del caso se respeta'
    );
  }

  @IsTest
  static void tierNuloConservaPrioridad() {
    mappings();
    Account acc = new Account(Name = 'Sin tier', Tier__c = 'Bronze');
    insert acc;
    Case c = buildCase(acc.Id);
    insert c;
    setPriority(c.Id, 'Medium');

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = null);
    Test.stopTest();

    Assert.areEqual(
      'Medium',
      priorityOf(c.Id),
      'Sin tier no hay mapeo: el caso conserva su prioridad'
    );
  }

  @IsTest
  static void variosCasosMismaCuenta() {
    Map<String, String> priorityByTier = mappings();
    String silver = priorityByTier.get('Silver');
    Account acc = new Account(Name = 'Varios', Tier__c = 'Bronze');
    insert acc;
    Case openA = buildCase(acc.Id);
    Case openB = buildCase(acc.Id);
    Case closedCase = buildCase(acc.Id);
    closedCase.Status = closedStatus();
    insert new List<Case>{ openA, openB, closedCase };
    String closedBefore = otherThan(silver);
    update new List<Case>{
      new Case(Id = openA.Id, Priority = 'Low'),
      new Case(Id = openB.Id, Priority = 'High'),
      new Case(Id = closedCase.Id, Priority = closedBefore)
    };

    Test.startTest();
    update new Account(Id = acc.Id, Tier__c = 'Silver');
    Test.stopTest();

    Assert.areEqual(silver, priorityOf(openA.Id), 'Abierto A pasa a Silver');
    Assert.areEqual(silver, priorityOf(openB.Id), 'Abierto B pasa a Silver');
    Assert.areEqual(
      closedBefore,
      priorityOf(closedCase.Id),
      'El cerrado no cambia'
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
