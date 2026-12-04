@IsTest
private class AccountDescriptionUpdaterTest {
  private static AccountDescriptionUpdater.Request buildRequest(
    Id accountId,
    String description
  ) {
    AccountDescriptionUpdater.Request req = new AccountDescriptionUpdater.Request();
    req.accountId = accountId;
    req.description = description;
    return req;
  }

  private static Account insertAccount(String description) {
    Account acc = new Account(Name = 'Cuenta Test', Description = description);
    insert acc;
    return acc;
  }

  private static String descriptionOf(Id accountId) {
    return [SELECT Description FROM Account WHERE Id = :accountId].Description;
  }

  @IsTest
  static void updatesDescriptionWhenItChanges() {
    Account acc = insertAccount('Descripción original');

    Test.startTest();
    List<AccountDescriptionUpdater.Result> results = AccountDescriptionUpdater.updateDescriptions(
      new List<AccountDescriptionUpdater.Request>{
        buildRequest(acc.Id, 'Cliente con contrato renovado')
      }
    );
    Test.stopTest();

    Assert.isTrue(
      results[0].isSuccess,
      'La solicitud válida debe terminar con éxito'
    );
    Assert.isTrue(
      results[0].wasUpdated,
      'Debe informar que la Cuenta se actualizó'
    );
    Assert.areEqual(
      'Cliente con contrato renovado',
      descriptionOf(acc.Id),
      'La Cuenta debe quedar con la nueva descripción'
    );
  }

  @IsTest
  static void doesNotUpdateWhenDescriptionIsTheSame() {
    Account acc = insertAccount('Sin cambios');

    Test.startTest();
    List<AccountDescriptionUpdater.Result> results = AccountDescriptionUpdater.updateDescriptions(
      new List<AccountDescriptionUpdater.Request>{
        buildRequest(acc.Id, 'Sin cambios')
      }
    );
    Integer dmlRows = Limits.getDmlRows();
    Test.stopTest();

    Assert.isTrue(results[0].isSuccess, 'Una descripción igual no es un error');
    Assert.isFalse(
      results[0].wasUpdated,
      'No debe actualizar si el dato no cambió'
    );
    Assert.areEqual(0, dmlRows, 'No debe ejecutar DML cuando no hay cambios');
  }

  @IsTest
  static void updatesWhenOnlyCaseChanges() {
    Account acc = insertAccount('cliente vip');

    Test.startTest();
    List<AccountDescriptionUpdater.Result> results = AccountDescriptionUpdater.updateDescriptions(
      new List<AccountDescriptionUpdater.Request>{
        buildRequest(acc.Id, 'Cliente VIP')
      }
    );
    Test.stopTest();

    Assert.isTrue(
      results[0].wasUpdated,
      'Un cambio solo de mayúsculas también es un cambio'
    );
    Assert.areEqual(
      'Cliente VIP',
      descriptionOf(acc.Id),
      'Debe guardar el texto exacto'
    );
  }

  @IsTest
  static void clearsDescriptionWhenInputIsBlank() {
    Account acc = insertAccount('Texto a borrar');

    Test.startTest();
    List<AccountDescriptionUpdater.Result> results = AccountDescriptionUpdater.updateDescriptions(
      new List<AccountDescriptionUpdater.Request>{ buildRequest(acc.Id, '   ') }
    );
    Test.stopTest();

    Assert.isTrue(
      results[0].wasUpdated,
      'Vaciar la descripción es un cambio válido'
    );
    Assert.isNull(descriptionOf(acc.Id), 'La descripción debe quedar vacía');
  }

  @IsTest
  static void returnsErrorForMissingOrDeletedAccount() {
    Account deleted = insertAccount('Se eliminará');
    Id deletedId = deleted.Id;
    delete deleted;

    Test.startTest();
    List<AccountDescriptionUpdater.Result> results = AccountDescriptionUpdater.updateDescriptions(
      new List<AccountDescriptionUpdater.Request>{
        buildRequest(null, 'Sin Id'),
        buildRequest(deletedId, 'Cuenta eliminada')
      }
    );
    Test.stopTest();

    Assert.areEqual(
      2,
      results.size(),
      'Debe devolver un resultado por solicitud'
    );
    for (AccountDescriptionUpdater.Result res : results) {
      Assert.isFalse(
        res.isSuccess,
        'Una Cuenta inexistente debe reportarse como error'
      );
      Assert.isFalse(res.wasUpdated, 'No debe informar actualización');
      Assert.areEqual(
        System.Label.Account_Description_Not_Found,
        res.errorMessage,
        'Debe devolver el mensaje configurado en la Custom Label'
      );
    }
  }

  @IsTest
  static void processes200AccountsInBulk() {
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < 200; i++) {
      accounts.add(
        new Account(Name = 'Cuenta Bulk ' + i, Description = 'Original ' + i)
      );
    }
    insert accounts;

    List<AccountDescriptionUpdater.Request> requests = new List<AccountDescriptionUpdater.Request>();
    for (Integer i = 0; i < accounts.size(); i++) {
      // Las pares cambian; las impares se envían igual y no deben actualizarse.
      String description = Math.mod(i, 2) == 0 ? 'Nueva ' + i : 'Original ' + i;
      requests.add(buildRequest(accounts[i].Id, description));
    }

    Test.startTest();
    List<AccountDescriptionUpdater.Result> results = AccountDescriptionUpdater.updateDescriptions(
      requests
    );
    Test.stopTest();

    Assert.areEqual(
      200,
      results.size(),
      'Debe devolver 200 resultados sin superar límites'
    );

    Integer reportedUpdates = 0;
    for (AccountDescriptionUpdater.Result res : results) {
      Assert.isTrue(
        res.isSuccess,
        'Todas las solicitudes del lote deben terminar con éxito'
      );
      if (res.wasUpdated) {
        reportedUpdates++;
      }
    }
    Assert.areEqual(
      100,
      reportedUpdates,
      'Solo las 100 Cuentas que cambiaron deben reportarse actualizadas'
    );

    Integer updatedCount = 0;
    Integer unchangedCount = 0;
    for (Account acc : [
      SELECT Description
      FROM Account
      WHERE Id IN :accounts
    ]) {
      if (acc.Description.startsWith('Nueva ')) {
        updatedCount++;
      } else if (acc.Description.startsWith('Original ')) {
        unchangedCount++;
      }
    }
    Assert.areEqual(
      100,
      updatedCount,
      'Las 100 Cuentas pares deben tener la nueva descripción'
    );
    Assert.areEqual(
      100,
      unchangedCount,
      'Las 100 Cuentas impares deben conservar su descripción'
    );
  }

  @IsTest
  static void returnsEmptyListForEmptyInput() {
    Test.startTest();
    List<AccountDescriptionUpdater.Result> results = AccountDescriptionUpdater.updateDescriptions(
      new List<AccountDescriptionUpdater.Request>()
    );
    Test.stopTest();

    Assert.isTrue(
      results.isEmpty(),
      'Sin solicitudes no debe haber resultados'
    );
  }
}
