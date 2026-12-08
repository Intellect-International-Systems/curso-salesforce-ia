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
}
