/**
 * Tests de AccountKeyClientController.
 * Lee el CMDT real (sin SeeAllData): el valor esperado sale de Rating_Threshold__mdt.
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class AccountKeyClientControllerTest {
  private static final String PERMISSION_SET = 'curso_accesoCampos_RatingThreshold';

  private static Decimal expectedHotThreshold() {
    Rating_Threshold__mdt hot = Rating_Threshold__mdt.getInstance('Hot');
    Assert.isNotNull(hot, 'Debe existir el registro Rating_Threshold.Hot');
    return hot.Min_Annual_Revenue__c;
  }

  @IsTest
  static void devuelveElUmbralDelRegistroHot() {
    Decimal expected = expectedHotThreshold();

    Test.startTest();
    Decimal threshold = AccountKeyClientController.getKeyClientThreshold();
    Test.stopTest();

    Assert.areEqual(
      expected,
      threshold,
      'El umbral de cliente clave debe ser el Min_Annual_Revenue__c de Hot'
    );
  }

  @IsTest
  static void elUmbralHotEsPositivo() {
    Test.startTest();
    Decimal threshold = AccountKeyClientController.getKeyClientThreshold();
    Test.stopTest();

    Assert.isNotNull(threshold, 'El umbral Hot debe tener valor');
    Assert.isTrue(
      threshold > 0,
      'Un umbral de cliente clave debe ser mayor que cero'
    );
  }

  @IsTest
  static void registroInexistenteDevuelveNull() {
    AccountKeyClientController.thresholdName = 'No_Existe_Umbral';

    Test.startTest();
    Decimal threshold = AccountKeyClientController.getKeyClientThreshold();
    Test.stopTest();

    Assert.isNull(
      threshold,
      'Sin registro de umbral no se debe inventar un valor: el LWC avisa que no está configurado'
    );
  }

  @IsTest
  static void coincideConElRegistroDeGetAll() {
    Rating_Threshold__mdt hot = Rating_Threshold__mdt.getAll().get('Hot');
    Assert.isNotNull(hot, 'getAll() debe incluir el registro Hot');

    Test.startTest();
    Decimal threshold = AccountKeyClientController.getKeyClientThreshold();
    Test.stopTest();

    Assert.areEqual(
      hot.Min_Annual_Revenue__c,
      threshold,
      'getInstance y getAll deben dar el mismo umbral'
    );
  }

  @IsTest
  static void usuarioEstandarConPermissionSetObtieneElUmbral() {
    Decimal expected = expectedHotThreshold();
    Profile standard = [
      SELECT Id
      FROM Profile
      WHERE
        UserType = 'Standard'
        AND PermissionsModifyAllData = FALSE
        AND PermissionsViewAllData = FALSE
      LIMIT 1
    ];
    User u = new User(
      Alias = 'akctest',
      Email = 'akc.test@example.com',
      EmailEncodingKey = 'UTF-8',
      LastName = 'AkcTest',
      LanguageLocaleKey = 'es',
      LocaleSidKey = 'es_ES',
      ProfileId = standard.Id,
      TimeZoneSidKey = 'America/Bogota',
      Username = 'akc.test.' + System.currentTimeMillis() + '@example.com'
    );
    insert u;
    PermissionSet ps = [
      SELECT Id
      FROM PermissionSet
      WHERE Name = :PERMISSION_SET
      LIMIT 1
    ];
    insert new PermissionSetAssignment(
      AssigneeId = u.Id,
      PermissionSetId = ps.Id
    );

    Decimal threshold;
    Test.startTest();
    System.runAs(u) {
      threshold = AccountKeyClientController.getKeyClientThreshold();
    }
    Test.stopTest();

    Assert.areEqual(
      expected,
      threshold,
      'Un usuario estándar con el permission set del proyecto debe ver el umbral'
    );
  }
}
