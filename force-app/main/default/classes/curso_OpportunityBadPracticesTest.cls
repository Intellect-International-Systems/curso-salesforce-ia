/**
 * Clase de prueba del trigger de DEMOSTRACIÓN curso_OpportunityBadPractices.
 *
 * ⚠️ Nota didáctica: estas pruebas solo usan 1 registro, por eso pasan.
 *    Un trigger mal hecho puede tener 100% de cobertura y aun así fallar
 *    en producción. Las buenas pruebas SIEMPRE incluyen un caso bulk (200 registros).
 */
@IsTest
private class curso_OpportunityBadPracticesTest {
  @TestSetup
  static void setup() {
    insert new Account(Name = 'Cuenta Demo Gold', Tier__c = 'Gold');
  }

  @IsTest
  static void insertarUnaOportunidad_aplicaDescuentoYCreaTask() {
    Account acc = [
      SELECT Id
      FROM Account
      WHERE Name = 'Cuenta Demo Gold'
      LIMIT 1
    ];

    Test.startTest();
    Opportunity opp = new Opportunity(
      Name = 'Opp Demo',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today().addDays(30)
    );
    insert opp;
    Test.stopTest();

    Opportunity result = [
      SELECT Discount__c, Description, NextStep
      FROM Opportunity
      WHERE Id = :opp.Id
    ];
    Assert.areEqual(
      20,
      result.Discount__c,
      'Una cuenta Gold debe recibir 20% de descuento'
    );
    Assert.isNotNull(
      result.Description,
      'El trigger debe llenar la descripción'
    );
    Assert.areEqual(
      'Llamar al cliente',
      result.NextStep,
      'El after insert debe actualizar NextStep'
    );
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Task WHERE WhatId = :opp.Id],
      'Debe crearse una Task de seguimiento'
    );
  }

  @IsTest
  static void actualizarOportunidad_pisaDescuentoManual() {
    Account acc = [
      SELECT Id
      FROM Account
      WHERE Name = 'Cuenta Demo Gold'
      LIMIT 1
    ];
    Opportunity opp = new Opportunity(
      Name = 'Opp Demo Update',
      AccountId = acc.Id,
      StageName = 'Prospecting',
      CloseDate = Date.today().addDays(30)
    );
    insert opp;

    Test.startTest();
    opp.Discount__c = 3; // cambio manual del usuario
    update opp;
    Test.stopTest();

    // Demuestra la mala práctica #3: el trigger ignora el cambio manual.
    Opportunity result = [
      SELECT Discount__c
      FROM Opportunity
      WHERE Id = :opp.Id
    ];
    Assert.areEqual(
      20,
      result.Discount__c,
      'El trigger sobrescribe el descuento manual (mala práctica #3)'
    );
  }

  /*
   * Caso bulk que demuestra el fallo (NO se ejecuta, por eso está comentado):
   * LimitException no se puede capturar con try/catch, así que la prueba fallaría.
   *
   * @IsTest
   * static void insertarEnBulk_fallaPorLimites() {
   *     Account acc = [SELECT Id FROM Account LIMIT 1];
   *     List<Opportunity> opps = new List<Opportunity>();
   *     for (Integer i = 0; i < 200; i++) {
   *         opps.add(new Opportunity(Name = 'Bulk ' + i, AccountId = acc.Id,
   *             StageName = 'Prospecting', CloseDate = Date.today()));
   *     }
   *     insert opps; // 💥 System.LimitException: Too many SOQL queries: 101
   * }
   */
}
