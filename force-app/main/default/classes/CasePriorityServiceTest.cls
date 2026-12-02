/**
 * Tests de la regla Case.Priority según Account.Tier__c y Tier_Priority__mdt.
 * Lee el CMDT real (sin SeeAllData): las prioridades esperadas salen del mapeo.
 * Cada caso arranca con una prioridad distinta a la esperada para que el assert
 * distinga "se asignó" de "ya estaba así".
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class CasePriorityServiceTest {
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

  private static Account insertAccount(String name, String tier) {
    Account acc = new Account(Name = name, Tier__c = tier);
    insert acc;
    return acc;
  }

  private static Case buildCase(Id accountId, String priority) {
    return new Case(
      Subject = 'Test',
      AccountId = accountId,
      Priority = priority
    );
  }

  private static String priorityOf(Id caseId) {
    return [SELECT Priority FROM Case WHERE Id = :caseId].Priority;
  }

  @IsTest
  static void insertWithTierAccountSetsMappedPriority() {
    Map<String, String> priorityByTier = mappings();
    Map<String, Case> caseByTier = new Map<String, Case>();
    for (String tier : priorityByTier.keySet()) {
      Account acc = insertAccount('Acc ' + tier, tier);
      caseByTier.put(
        tier,
        buildCase(acc.Id, otherThan(priorityByTier.get(tier)))
      );
    }

    Test.startTest();
    insert caseByTier.values();
    Test.stopTest();

    for (String tier : caseByTier.keySet()) {
      Assert.areEqual(
        priorityByTier.get(tier),
        priorityOf(caseByTier.get(tier).Id),
        'Un caso de una cuenta ' + tier + ' debe tomar la prioridad del mapeo'
      );
    }
  }

  @IsTest
  static void insertWithoutAccountKeepsPriority() {
    Case c = buildCase(null, 'High');

    Test.startTest();
    insert c;
    Test.stopTest();

    Assert.areEqual(
      'High',
      priorityOf(c.Id),
      'Sin cuenta la prioridad no cambia'
    );
  }

  @IsTest
  static void insertAccountWithoutTierKeepsPriority() {
    Account acc = insertAccount('NoTier', null);
    Case c = buildCase(acc.Id, 'High');

    Test.startTest();
    insert c;
    Test.stopTest();

    Assert.areEqual(
      'High',
      priorityOf(c.Id),
      'Cuenta sin tier: la prioridad no cambia'
    );
  }

  @IsTest
  static void unmappedTierResolvesToNoPriority() {
    // Account.Tier__c es un picklist restringido: un tier sin mapeo solo se prueba en unitario.
    Map<String, String> priorityByTier = mappings();

    Assert.isNull(
      CasePriorityService.resolvePriority('Platinum', priorityByTier),
      'Un tier sin mapeo no debe producir prioridad'
    );
    Assert.isNull(
      CasePriorityService.resolvePriority(null, priorityByTier),
      'Sin tier no debe producir prioridad'
    );
    Assert.areEqual(
      priorityByTier.get('Gold'),
      CasePriorityService.resolvePriority('Gold', priorityByTier),
      'Un tier mapeado devuelve su prioridad'
    );
  }

  @IsTest
  static void updateAccountChangeSetsNewPriority() {
    Map<String, String> priorityByTier = mappings();
    Account bronze = insertAccount('Bronze Acc', 'Bronze');
    Account gold = insertAccount('Gold Acc', 'Gold');
    Case c = buildCase(bronze.Id, null);
    insert c;
    Assert.areEqual(
      priorityByTier.get('Bronze'),
      priorityOf(c.Id),
      'Precondición: prioridad de Bronze'
    );

    Test.startTest();
    // Solo los campos que cambian: el objeto en memoria no trae lo que puso el trigger.
    update new Case(Id = c.Id, AccountId = gold.Id);
    Test.stopTest();

    Assert.areEqual(
      priorityByTier.get('Gold'),
      priorityOf(c.Id),
      'Al cambiar a una cuenta Gold el caso toma la prioridad de Gold'
    );
  }

  @IsTest
  static void updateWithoutAccountChangeRespectsManualPriority() {
    Map<String, String> priorityByTier = mappings();
    Account gold = insertAccount('Gold Acc', 'Gold');
    Case c = buildCase(gold.Id, null);
    insert c;
    String manual = otherThan(priorityByTier.get('Gold'));

    Test.startTest();
    update new Case(Id = c.Id, Priority = manual);
    Test.stopTest();

    Assert.areEqual(
      manual,
      priorityOf(c.Id),
      'Si la cuenta no cambia se respeta la prioridad manual'
    );
  }

  @IsTest
  static void updateRemovingAccountKeepsPriority() {
    Map<String, String> priorityByTier = mappings();
    Account gold = insertAccount('Gold Acc', 'Gold');
    Case c = buildCase(gold.Id, null);
    insert c;

    Test.startTest();
    // Solo los campos que cambian: el objeto en memoria no trae lo que puso el trigger.
    update new Case(Id = c.Id, AccountId = null);
    Test.stopTest();

    Assert.areEqual(
      priorityByTier.get('Gold'),
      priorityOf(c.Id),
      'Al quitar la cuenta la prioridad no cambia'
    );
  }

  @IsTest
  static void bypassedHandlerSkipsPriorityRule() {
    Map<String, String> priorityByTier = mappings();
    Account gold = insertAccount('Gold Acc', 'Gold');
    String initial = otherThan(priorityByTier.get('Gold'));
    Case bypassed = buildCase(gold.Id, initial);
    Case afterBypass = buildCase(gold.Id, initial);

    Test.startTest();
    TriggerHandler.bypass('CaseTriggerHandler');
    insert bypassed;
    TriggerHandler.clearBypass('CaseTriggerHandler');
    insert afterBypass;
    Test.stopTest();

    Assert.areEqual(
      initial,
      priorityOf(bypassed.Id),
      'Con bypass la regla no se aplica'
    );
    Assert.areEqual(
      priorityByTier.get('Gold'),
      priorityOf(afterBypass.Id),
      'Al quitar el bypass la regla vuelve a aplicarse'
    );
  }

  @IsTest
  static void bulkInsertAndUpdate200Cases() {
    Map<String, String> priorityByTier = mappings();
    List<Account> accounts = new List<Account>{
      new Account(Name = 'Bulk Gold', Tier__c = 'Gold'),
      new Account(Name = 'Bulk Silver', Tier__c = 'Silver'),
      new Account(Name = 'Bulk Bronze', Tier__c = 'Bronze')
    };
    insert accounts;
    Account gold = accounts[0];
    Account bronze = accounts[2];

    List<Case> cases = new List<Case>();
    for (Integer i = 0; i < 200; i++) {
      cases.add(buildCase(accounts[Math.mod(i, 3)].Id, null));
    }

    Test.startTest();
    insert cases;
    Integer queriesAfterInsert = Limits.getQueries();
    for (Case c : cases) {
      c.AccountId = c.AccountId == gold.Id ? bronze.Id : gold.Id;
    }
    update cases;
    Test.stopTest();

    Assert.isTrue(
      queriesAfterInsert <= 1,
      'El insert de 200 casos debe usar como máximo una SOQL'
    );
    Map<Id, String> expectedByAccount = new Map<Id, String>{
      gold.Id => priorityByTier.get('Gold'),
      bronze.Id => priorityByTier.get('Bronze')
    };
    for (Case c : [SELECT AccountId, Priority FROM Case WHERE Id IN :cases]) {
      Assert.areEqual(
        expectedByAccount.get(c.AccountId),
        c.Priority,
        'Cada caso debe tener la prioridad del tier de su nueva cuenta'
      );
    }
  }
}
