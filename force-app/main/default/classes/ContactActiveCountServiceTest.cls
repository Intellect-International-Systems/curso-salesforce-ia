/**
 * Tests de ContactTriggerHandler y ContactActiveCountService.
 * Generado por IA: requiere revisión humana.
 */
@IsTest
private class ContactActiveCountServiceTest {
  @TestSetup
  static void setup() {
    insert new List<Account>{
      new Account(Name = 'Cuenta A'),
      new Account(Name = 'Cuenta B')
    };
  }

  private static Account acc(String name) {
    return [SELECT Id FROM Account WHERE Name = :name LIMIT 1];
  }

  private static Decimal count(Id accountId) {
    return [SELECT Active_Contacts__c FROM Account WHERE Id = :accountId]
    .Active_Contacts__c;
  }

  @IsTest
  static void insertActivoEInactivo() {
    Account a = acc('Cuenta A');
    Test.startTest();
    insert new List<Contact>{
      new Contact(LastName = 'Act1', AccountId = a.Id, Is_Active__c = true),
      new Contact(LastName = 'Act2', AccountId = a.Id, Is_Active__c = true),
      new Contact(LastName = 'Inact', AccountId = a.Id, Is_Active__c = false)
    };
    Test.stopTest();
    Assert.areEqual(
      2,
      count(a.Id),
      'Solo los contactos activos deben contarse'
    );
  }

  @IsTest
  static void desmarcarActivoResta() {
    Account a = acc('Cuenta A');
    Contact c = new Contact(LastName = 'C1', AccountId = a.Id);
    insert c;
    Assert.areEqual(1, count(a.Id), 'Por defecto el contacto es activo');

    Test.startTest();
    c.Is_Active__c = false;
    update c;
    Test.stopTest();
    Assert.areEqual(
      0,
      count(a.Id),
      'Al desmarcar Is_Active__c el contador debe bajar a 0'
    );
  }

  @IsTest
  static void cambioDeCuentaRestaYSuma() {
    Account a = acc('Cuenta A');
    Account b = acc('Cuenta B');
    Contact c = new Contact(LastName = 'Mov', AccountId = a.Id);
    insert c;

    Test.startTest();
    c.AccountId = b.Id;
    update c;
    Test.stopTest();
    Assert.areEqual(0, count(a.Id), 'La cuenta anterior debe restar');
    Assert.areEqual(1, count(b.Id), 'La cuenta nueva debe sumar');
  }

  @IsTest
  static void deleteYUndelete() {
    Account a = acc('Cuenta A');
    Contact c = new Contact(LastName = 'Del', AccountId = a.Id);
    insert c;

    Test.startTest();
    delete c;
    Assert.areEqual(0, count(a.Id), 'Al eliminar el contador debe bajar');
    undelete c;
    Test.stopTest();
    Assert.areEqual(1, count(a.Id), 'Al restaurar el contador debe subir');
  }

  @IsTest
  static void contactoSinCuentaNoFalla() {
    Test.startTest();
    Contact c = new Contact(LastName = 'Huerfano');
    insert c;
    c.Is_Active__c = false;
    update c;
    delete c;
    Test.stopTest();
    Assert.areEqual(
      1,
      [SELECT COUNT() FROM Contact WHERE LastName = 'Huerfano' ALL ROWS],
      'El contacto sin cuenta se procesó sin errores'
    );
  }

  @IsTest
  static void bulk200Contactos() {
    Account a = acc('Cuenta A');
    List<Contact> contacts = new List<Contact>();
    for (Integer i = 0; i < 200; i++) {
      contacts.add(
        new Contact(
          LastName = 'Bulk' + i,
          AccountId = a.Id,
          Is_Active__c = Math.mod(i, 2) == 0
        )
      );
    }
    Test.startTest();
    insert contacts;
    Test.stopTest();
    Assert.areEqual(100, count(a.Id), '100 de 200 contactos son activos');
  }

  @IsTest
  static void mergeRecalculaCuentaMaestra() {
    Account a = acc('Cuenta A');
    Account b = acc('Cuenta B');
    Contact master = new Contact(LastName = 'Master', AccountId = a.Id);
    Contact loser = new Contact(LastName = 'Loser', AccountId = b.Id);
    insert new List<Contact>{ master, loser };

    Test.startTest();
    merge master loser;
    Test.stopTest();
    Assert.areEqual(1, count(a.Id), 'La cuenta del maestro conserva 1');
    Assert.areEqual(
      0,
      count(b.Id),
      'La cuenta del contacto perdedor debe quedar en 0'
    );
  }

  @IsTest
  static void recalculateConNullOVacioNoFalla() {
    Test.startTest();
    ContactActiveCountService.recalculate(null);
    ContactActiveCountService.recalculate(new Set<Id>());
    Test.stopTest();
    Assert.isTrue(true, 'Sin cuentas no se ejecuta nada');
  }
}
