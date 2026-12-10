/**
 * Tests de AccountWonOpportunityService.
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountWonOpportunityServiceTest {
  @TestSetup
  static void setup() {
    insert new List<Account>{
      new Account(Name = 'Con ganadas'),
      new Account(Name = 'Solo abiertas y perdidas'),
      new Account(Name = 'Mixta'),
      new Account(Name = 'Sin oportunidades'),
      new Account(Name = 'Ganada sin monto')
    };
  }

  private static Id accId(String name) {
    return [SELECT Id FROM Account WHERE Name = :name LIMIT 1].Id;
  }

  private static String wonStage() {
    return [
      SELECT ApiName
      FROM OpportunityStage
      WHERE IsActive = TRUE AND IsWon = TRUE AND IsClosed = TRUE
      LIMIT 1
    ]
    .ApiName;
  }

  private static String lostStage() {
    return [
      SELECT ApiName
      FROM OpportunityStage
      WHERE IsActive = TRUE AND IsWon = FALSE AND IsClosed = TRUE
      LIMIT 1
    ]
    .ApiName;
  }

  private static String openStage() {
    return [
      SELECT ApiName
      FROM OpportunityStage
      WHERE IsActive = TRUE AND IsClosed = FALSE
      LIMIT 1
    ]
    .ApiName;
  }

  private static Opportunity opp(Id accountId, String stage, Decimal amount) {
    return new Opportunity(
      Name = 'Opp ' + stage,
      AccountId = accountId,
      StageName = stage,
      Amount = amount,
      CloseDate = Date.today().addDays(30)
    );
  }

  @IsTest
  static void sumaVariasGanadas() {
    Id a = accId('Con ganadas');
    insert new List<Opportunity>{
      opp(a, wonStage(), 100),
      opp(a, wonStage(), 250.50),
      opp(a, wonStage(), 49.50)
    };
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();
    Assert.areEqual(1, result.size(), 'Solo la cuenta consultada');
    Assert.areEqual(400, result.get(a), 'Debe sumar todas las ganadas');
  }

  @IsTest
  static void soloAbiertasYPerdidasDevuelveCero() {
    Id a = accId('Solo abiertas y perdidas');
    insert new List<Opportunity>{
      opp(a, openStage(), 500),
      opp(a, lostStage(), 700)
    };
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();
    Assert.isTrue(result.containsKey(a), 'La cuenta debe estar en el mapa');
    Assert.areEqual(0, result.get(a), 'Abiertas y perdidas no suman');
  }

  @IsTest
  static void cuentaMixtaSoloSumaGanadas() {
    Id a = accId('Mixta');
    insert new List<Opportunity>{
      opp(a, wonStage(), 300),
      opp(a, openStage(), 1000),
      opp(a, lostStage(), 2000)
    };
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();
    Assert.areEqual(300, result.get(a), 'Solo cuenta la oportunidad ganada');
  }

  @IsTest
  static void cuentaSinOportunidadesDevuelveCero() {
    Id a = accId('Sin oportunidades');
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();
    Assert.isTrue(result.containsKey(a), 'La cuenta debe estar en el mapa');
    Assert.areEqual(0, result.get(a), 'Sin oportunidades el total es 0');
  }

  @IsTest
  static void ganadaSinAmountSumaCero() {
    Id a = accId('Ganada sin monto');
    insert new List<Opportunity>{ opp(a, wonStage(), null) };
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();
    Assert.areEqual(0, result.get(a), 'Amount null debe contar como 0');
  }

  @IsTest
  static void ganadaSinAmountNoAfectaLaSuma() {
    Id a = accId('Con ganadas');
    insert new List<Opportunity>{
      opp(a, wonStage(), null),
      opp(a, wonStage(), 80)
    };
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();
    Assert.areEqual(80, result.get(a), 'El Amount null no debe romper la suma');
  }

  @IsTest
  static void listaNullOVaciaDevuelveMapaVacio() {
    Test.startTest();
    Map<Id, Decimal> fromNull = AccountWonOpportunityService.getWonAmountByAccount(
      null
    );
    Map<Id, Decimal> fromEmpty = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>()
    );
    Map<Id, Decimal> onlyNulls = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ null }
    );
    Test.stopTest();
    Assert.isNotNull(fromNull, 'Nunca debe devolver null');
    Assert.isTrue(fromNull.isEmpty(), 'Lista null -> mapa vacío');
    Assert.isNotNull(fromEmpty, 'Nunca debe devolver null');
    Assert.isTrue(fromEmpty.isEmpty(), 'Lista vacía -> mapa vacío');
    Assert.isTrue(onlyNulls.isEmpty(), 'Solo nulos -> mapa vacío');
  }

  @IsTest
  static void ignoraNulosYDeduplicaIds() {
    Id a = accId('Con ganadas');
    Id b = accId('Sin oportunidades');
    insert new List<Opportunity>{ opp(a, wonStage(), 120) };
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ a, null, a, b, b }
    );
    Test.stopTest();
    Assert.areEqual(2, result.size(), 'Sin nulos ni duplicados');
    Assert.areEqual(120, result.get(a), 'No debe duplicar el monto');
    Assert.areEqual(0, result.get(b), 'Sin ganadas -> 0');
  }

  @IsTest
  static void cuentaInexistenteDevuelveCero() {
    Id a = accId('Con ganadas');
    Id fake = Id.valueOf(
      a.getSObjectType().getDescribe().getKeyPrefix() + '000000000001'
    );
    Test.startTest();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      new List<Id>{ fake }
    );
    Test.stopTest();
    Assert.areEqual(0, result.get(fake), 'Id inexistente -> 0');
  }

  @IsTest
  static void loteDe200CuentasUnSoloSoql() {
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < 200; i++) {
      accounts.add(new Account(Name = 'Lote ' + i));
    }
    insert accounts;

    String won = wonStage();
    String open = openStage();
    List<Opportunity> opps = new List<Opportunity>();
    for (Integer i = 0; i < 200; i++) {
      opps.add(opp(accounts[i].Id, won, 10 + i));
      opps.add(opp(accounts[i].Id, won, 5));
      opps.add(opp(accounts[i].Id, open, 9999));
    }
    insert opps;

    List<Id> ids = new List<Id>();
    for (Account a : accounts) {
      ids.add(a.Id);
    }

    Test.startTest();
    Integer before = Limits.getQueries();
    Map<Id, Decimal> result = AccountWonOpportunityService.getWonAmountByAccount(
      ids
    );
    Integer used = Limits.getQueries() - before;
    Test.stopTest();

    Assert.areEqual(1, used, 'Debe usar un solo SOQL para 200 cuentas');
    Assert.areEqual(200, result.size(), 'Una entrada por cuenta');
    for (Integer i = 0; i < 200; i++) {
      Assert.areEqual(
        15 + i,
        result.get(accounts[i].Id),
        'Total incorrecto en la cuenta ' + i
      );
    }
  }
}
