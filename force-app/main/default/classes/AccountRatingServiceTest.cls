/**
 * Tests de la regla Rating = Hot según Rating_Threshold__mdt('Hot').
 * Lee el CMDT real (sin SeeAllData): los valores se calculan a partir del umbral.
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountRatingServiceTest {
  private static Decimal hotThreshold() {
    Decimal threshold = AccountRatingService.getHotMinRevenue();
    Assert.isNotNull(
      threshold,
      'Debe existir el registro Hot de Rating_Threshold__mdt con Min_Annual_Revenue__c'
    );
    return threshold;
  }

  private static Account buildAccount(
    String name,
    Decimal revenue,
    String rating
  ) {
    return new Account(Name = name, AnnualRevenue = revenue, Rating = rating);
  }

  private static Account reload(Id accountId) {
    return [
      SELECT Id, Rating, AnnualRevenue
      FROM Account
      WHERE Id = :accountId
    ];
  }

  @IsTest
  static void insertAboveThresholdSetsHot() {
    Account acc = buildAccount('Above', hotThreshold() + 1, 'Cold');

    Test.startTest();
    insert acc;
    Test.stopTest();

    Assert.areEqual(
      'Hot',
      reload(acc.Id).Rating,
      'Una cuenta con facturación mayor al umbral debe quedar Hot'
    );
  }

  @IsTest
  static void insertEqualToThresholdKeepsRating() {
    Account acc = buildAccount('Equal', hotThreshold(), 'Warm');

    Test.startTest();
    insert acc;
    Test.stopTest();

    Assert.areEqual(
      'Warm',
      reload(acc.Id).Rating,
      'Igual al umbral no es "mayor que": el Rating no cambia'
    );
  }

  @IsTest
  static void insertBelowThresholdKeepsRating() {
    Account acc = buildAccount('Below', hotThreshold() - 1, 'Cold');

    Test.startTest();
    insert acc;
    Test.stopTest();

    Assert.areEqual(
      'Cold',
      reload(acc.Id).Rating,
      'Por debajo del umbral el Rating no cambia'
    );
  }

  @IsTest
  static void insertWithoutRevenueKeepsRating() {
    Account acc = buildAccount('NoRevenue', null, null);

    Test.startTest();
    insert acc;
    Test.stopTest();

    Assert.isNull(
      reload(acc.Id).Rating,
      'Sin facturación el Rating no se asigna'
    );
  }

  @IsTest
  static void updateRevenueAboveThresholdSetsHot() {
    Account acc = buildAccount('GrowsUp', hotThreshold() - 1, 'Warm');
    insert acc;

    Test.startTest();
    acc.AnnualRevenue = hotThreshold() + 1;
    update acc;
    Test.stopTest();

    Assert.areEqual(
      'Hot',
      reload(acc.Id).Rating,
      'Al subir la facturación por encima del umbral debe pasar a Hot'
    );
  }

  @IsTest
  static void updateRevenueDropKeepsHot() {
    Account acc = buildAccount('GoesDown', hotThreshold() + 1, 'Cold');
    insert acc;
    Assert.areEqual(
      'Hot',
      reload(acc.Id).Rating,
      'Precondición: la cuenta inicia Hot'
    );

    Test.startTest();
    // Solo se envía AnnualRevenue: el acc en memoria aún trae Rating = 'Cold'.
    update new Account(Id = acc.Id, AnnualRevenue = hotThreshold() - 1);
    Test.stopTest();

    Assert.areEqual(
      'Hot',
      reload(acc.Id).Rating,
      'Si la facturación baja después, el Rating no se revierte'
    );
  }

  @IsTest
  static void updateWithoutRevenueChangeRespectsManualRating() {
    Account acc = buildAccount('Manual', hotThreshold() + 1, null);
    insert acc;

    Test.startTest();
    acc.Rating = 'Warm';
    update acc;
    Test.stopTest();

    Assert.areEqual(
      'Warm',
      reload(acc.Id).Rating,
      'Si AnnualRevenue no cambia, se respeta el Rating manual'
    );
  }

  @IsTest
  static void bypassedHandlerSkipsRatingRule() {
    Decimal threshold = hotThreshold();
    Account bypassed = buildAccount('Bypassed', threshold + 1, 'Cold');
    Account afterBypass = buildAccount('AfterBypass', threshold + 1, 'Cold');

    Test.startTest();
    TriggerHandler.bypass('AccountTriggerHandler');
    insert bypassed;
    TriggerHandler.clearBypass('AccountTriggerHandler');
    insert afterBypass;
    Test.stopTest();

    Assert.areEqual(
      'Cold',
      reload(bypassed.Id).Rating,
      'Con el handler en bypass la regla de Rating no se aplica'
    );
    Assert.areEqual(
      'Hot',
      reload(afterBypass.Id).Rating,
      'Al quitar el bypass la regla vuelve a aplicarse'
    );
  }

  @IsTest
  static void deleteAndUndeleteKeepRating() {
    Account acc = buildAccount('DeleteUndelete', hotThreshold() + 1, 'Cold');
    insert acc;

    Test.startTest();
    delete acc;
    Integer activeAfterDelete = [
      SELECT COUNT()
      FROM Account
      WHERE Id = :acc.Id
    ];
    undelete acc;
    Test.stopTest();

    Assert.areEqual(
      0,
      activeAfterDelete,
      'El borrado no debe bloquearse: la cuenta sale de los registros activos'
    );
    Assert.areEqual(
      'Hot',
      reload(acc.Id).Rating,
      'Al recuperar la cuenta conserva el Rating Hot que tenía'
    );
  }

  @IsTest
  static void bulkInsertAndUpdate200Records() {
    Decimal threshold = hotThreshold();
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < 200; i++) {
      Decimal revenue = Math.mod(i, 2) == 0 ? threshold + 1 : threshold - 1;
      accounts.add(buildAccount('Bulk ' + i, revenue, 'Cold'));
    }

    Test.startTest();
    insert accounts;
    for (Account acc : accounts) {
      acc.AnnualRevenue = threshold + 100;
    }
    update accounts;
    Test.stopTest();

    Integer hotCount = [
      SELECT COUNT()
      FROM Account
      WHERE Id IN :accounts AND Rating = 'Hot'
    ];
    Assert.areEqual(
      200,
      hotCount,
      'Las 200 cuentas deben quedar Hot tras superar el umbral'
    );
  }
}
