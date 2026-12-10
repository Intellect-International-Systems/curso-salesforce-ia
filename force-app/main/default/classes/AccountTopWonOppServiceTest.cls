/**
 * Tests de AccountTopWonOppService.
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountTopWonOppServiceTest {
  @TestSetup
  static void setup() {
    insert new List<Account>{
      new Account(Name = 'Varias ganadas'),
      new Account(Name = 'Empate de monto'),
      new Account(Name = 'Solo abiertas y perdidas'),
      new Account(Name = 'Ganada sin monto'),
      new Account(Name = 'Ganada sin monto y con monto'),
      new Account(Name = 'Sin oportunidades')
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

  private static Opportunity opp(
    Id accountId,
    String name,
    String stage,
    Decimal amount,
    Date closeDate
  ) {
    return new Opportunity(
      Name = name,
      AccountId = accountId,
      StageName = stage,
      Amount = amount,
      CloseDate = closeDate
    );
  }

  @IsTest
  static void devuelveLaGanadaDeMayorMonto() {
    Id a = accId('Varias ganadas');
    String won = wonStage();
    Date d = Date.today();
    Opportunity small = opp(a, 'Chica', won, 100, d);
    Opportunity big = opp(a, 'Grande', won, 900, d);
    Opportunity mid = opp(a, 'Media', won, 300, d);
    insert new List<Opportunity>{ small, big, mid };

    Test.startTest();
    Map<Id, Opportunity> result = AccountTopWonOppService.getTopWonByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();

    Assert.areEqual(1, result.size(), 'Solo la cuenta consultada');
    Assert.areEqual(big.Id, result.get(a).Id, 'Debe ser la de mayor monto');
    Assert.areEqual(900, result.get(a).Amount, 'Monto de la mayor');
  }

  @IsTest
  static void empateDeMontoGanaCloseDateMasReciente() {
    Id a = accId('Empate de monto');
    String won = wonStage();
    Opportunity older = opp(a, 'Vieja', won, 500, Date.today().addDays(-10));
    Opportunity newer = opp(a, 'Reciente', won, 500, Date.today().addDays(5));
    Opportunity oldest = opp(a, 'Mas vieja', won, 500, Date.today().addDays(-30));
    insert new List<Opportunity>{ older, newer, oldest };

    Test.startTest();
    Map<Id, Opportunity> result = AccountTopWonOppService.getTopWonByAccount(
      new List<Id>{ a }
    );
    Test.stopTest();

    Assert.areEqual(
      newer.Id,
      result.get(a).Id,
      'En empate de monto gana la de CloseDate más reciente'
    );
  }

  @IsTest
  static void soloAbiertasOPerdidasNoApareceEnElMapa() {
    Id a = accId('Solo abiertas y perdidas');
    Id b = accId('Sin oportunidades');
    insert new List<Opportunity>{
      opp(a, 'Abierta', openStage(), 5000, Date.today().addDays(30)),
      opp(a, 'Perdida', lostStage(), 7000, Date.today())
    };

    Test.startTest();
    Map<Id, Opportunity> result = AccountTopWonOppService.getTopWonByAccount(
      new List<Id>{ a, b }
    );
    Test.stopTest();

    Assert.isFalse(
      result.containsKey(a),
      'Abiertas y perdidas no cuentan como ganadas'
    );
    Assert.isFalse(result.containsKey(b), 'Sin oportunidades no aparece');
    Assert.isTrue(result.isEmpty(), 'Ninguna cuenta con ganadas');
  }

  @IsTest
  static void ganadasSinMontoSeIgnoran() {
    Id onlyNoAmount = accId('Ganada sin monto');
    Id mixed = accId('Ganada sin monto y con monto');
    String won = wonStage();
    Opportunity withAmount = opp(mixed, 'Con monto', won, 80, Date.today());
    insert new List<Opportunity>{
      opp(onlyNoAmount, 'Sin monto', won, null, Date.today()),
      opp(mixed, 'Sin monto', won, null, Date.today().addDays(10)),
      withAmount
    };

    Test.startTest();
    Map<Id, Opportunity> result = AccountTopWonOppService.getTopWonByAccount(
      new List<Id>{ onlyNoAmount, mixed }
    );
    Test.stopTest();

    Assert.isFalse(
      result.containsKey(onlyNoAmount),
      'Solo ganadas sin monto no aparece'
    );
    Assert.areEqual(
      withAmount.Id,
      result.get(mixed).Id,
      'Debe devolver la ganada que tiene monto'
    );
    Assert.areEqual(80, result.get(mixed).Amount, 'Monto de la que tiene monto');
  }

  @IsTest
  static void listaNullVaciaNulosYDuplicados() {
    Id a = accId('Varias ganadas');
    String won = wonStage();
    Opportunity top = opp(a, 'Top', won, 250, Date.today());
    insert new List<Opportunity>{ top, opp(a, 'Otra', won, 10, Date.today()) };

    Test.startTest();
    Map<Id, Opportunity> fromNull = AccountTopWonOppService.getTopWonByAccount(null);
    Map<Id, Opportunity> fromEmpty = AccountTopWonOppService.getTopWonByAccount(
      new List<Id>()
    );
    Map<Id, Opportunity> onlyNulls = AccountTopWonOppService.getTopWonByAccount(
      new List<Id>{ null }
    );
    Map<Id, Opportunity> mixed = AccountTopWonOppService.getTopWonByAccount(
      new List<Id>{ a, null, a }
    );
    Test.stopTest();

    Assert.isNotNull(fromNull, 'Nunca debe devolver null');
    Assert.isTrue(fromNull.isEmpty(), 'Lista null -> mapa vacío');
    Assert.isTrue(fromEmpty.isEmpty(), 'Lista vacía -> mapa vacío');
    Assert.isTrue(onlyNulls.isEmpty(), 'Solo nulos -> mapa vacío');
    Assert.areEqual(1, mixed.size(), 'Sin nulos ni duplicados');
    Assert.areEqual(top.Id, mixed.get(a).Id, 'Debe devolver la de mayor monto');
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
    String lost = lostStage();
    Date d = Date.today();
    List<Opportunity> opps = new List<Opportunity>();
    for (Integer i = 0; i < 200; i++) {
      Id accountId = accounts[i].Id;
      opps.add(opp(accountId, 'Abierta ' + i, open, 9999, d));
      opps.add(opp(accountId, 'Perdida ' + i, lost, 8888, d));
      if (Math.mod(i, 5) != 0) {
        opps.add(opp(accountId, 'Ganada top ' + i, won, 10 + i, d));
        opps.add(opp(accountId, 'Ganada chica ' + i, won, 5, d));
      }
    }
    insert opps;

    List<Id> ids = new List<Id>();
    for (Account a : accounts) {
      ids.add(a.Id);
    }

    Test.startTest();
    Integer before = Limits.getQueries();
    Map<Id, Opportunity> result = AccountTopWonOppService.getTopWonByAccount(ids);
    Integer used = Limits.getQueries() - before;
    Test.stopTest();

    Assert.areEqual(1, used, 'Debe usar un solo SOQL para 200 cuentas');
    Assert.areEqual(160, result.size(), 'Solo las cuentas con ganadas (i no múltiplo de 5)');
    for (Integer i = 0; i < 200; i++) {
      Id accountId = accounts[i].Id;
      if (Math.mod(i, 5) == 0) {
        Assert.isFalse(result.containsKey(accountId), 'Sin ganadas: cuenta ' + i);
      } else {
        Assert.areEqual(
          10 + i,
          result.get(accountId).Amount,
          'Monto máximo incorrecto en la cuenta ' + i
        );
        Assert.areEqual(
          accountId,
          result.get(accountId).AccountId,
          'La oportunidad debe pertenecer a su cuenta ' + i
        );
      }
    }
  }
}
