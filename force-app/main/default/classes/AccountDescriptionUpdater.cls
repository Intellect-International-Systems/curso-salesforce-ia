/**
 * Acción invocable desde Flow que actualiza la descripción de una o varias Cuentas.
 *
 * - Procesa la lista completa en bloque: 1 SOQL y 1 DML sin importar el tamaño (200+).
 * - Solo actualiza si la descripción cambió (comparación sensible a mayúsculas).
 * - Respeta permisos del usuario: SOQL WITH USER_MODE y DML en AccessLevel.USER_MODE.
 * - Devuelve un resultado por cada solicitud, en el mismo orden, sin lanzar excepción
 *   ante errores de registro (el Flow decide qué mostrar).
 */
public with sharing class AccountDescriptionUpdater {
  public class Request {
    @InvocableVariable(
      label='Account Id'
      description='Id de la Cuenta a actualizar'
      required=true
    )
    public Id accountId;

    @InvocableVariable(
      label='New Description'
      description='Nueva descripción; vacía la limpia'
    )
    public String description;
  }

  public class Result {
    @InvocableVariable(
      label='Is Success'
      description='true si la solicitud terminó sin error'
    )
    public Boolean isSuccess = false;

    @InvocableVariable(
      label='Was Updated'
      description='true si se guardó un cambio en la Cuenta'
    )
    public Boolean wasUpdated = false;

    @InvocableVariable(
      label='Error Message'
      description='Detalle del error cuando isSuccess es false'
    )
    public String errorMessage;
  }

  @InvocableMethod(
    label='Update Account Description'
    description='Actualiza la descripción de la Cuenta solo si cambió'
    category='Account'
  )
  public static List<Result> updateDescriptions(List<Request> requests) {
    List<Result> results = new List<Result>();
    if (requests == null || requests.isEmpty()) {
      return results;
    }

    Set<Id> accountIds = new Set<Id>();
    for (Request req : requests) {
      results.add(new Result());
      if (req != null && req.accountId != null) {
        accountIds.add(req.accountId);
      }
    }

    Map<Id, Account> existingById = new Map<Id, Account>(
      [
        SELECT Id, Description
        FROM Account
        WHERE Id IN :accountIds
        WITH USER_MODE
      ]
    );

    // Una sola Cuenta por Id en el DML; si se repite, gana la última solicitud.
    Map<Id, Account> toUpdateById = new Map<Id, Account>();
    Map<Id, List<Integer>> requestIndexesById = new Map<Id, List<Integer>>();

    for (Integer i = 0; i < requests.size(); i++) {
      Request req = requests[i];
      Result res = results[i];
      Id accountId = req?.accountId;

      if (accountId == null || !existingById.containsKey(accountId)) {
        res.errorMessage = System.Label.Account_Description_Not_Found;
        continue;
      }

      String newDescription = String.isBlank(req.description)
        ? null
        : req.description;
      if (
        isSameText(existingById.get(accountId).Description, newDescription) &&
        !toUpdateById.containsKey(accountId)
      ) {
        res.isSuccess = true;
        continue;
      }

      toUpdateById.put(
        accountId,
        new Account(Id = accountId, Description = newDescription)
      );
      if (!requestIndexesById.containsKey(accountId)) {
        requestIndexesById.put(accountId, new List<Integer>());
      }
      requestIndexesById.get(accountId).add(i);
    }

    if (toUpdateById.isEmpty()) {
      return results;
    }

    List<Account> toUpdate = toUpdateById.values();
    List<Database.SaveResult> saveResults = Database.update(
      toUpdate,
      false,
      AccessLevel.USER_MODE
    );

    for (Integer i = 0; i < saveResults.size(); i++) {
      Database.SaveResult sr = saveResults[i];
      String error = sr.isSuccess() ? null : joinErrors(sr.getErrors());
      for (Integer idx : requestIndexesById.get(toUpdate[i].Id)) {
        results[idx].isSuccess = sr.isSuccess();
        results[idx].wasUpdated = sr.isSuccess();
        results[idx].errorMessage = error;
      }
    }
    return results;
  }

  // En Apex "==" entre Strings ignora mayúsculas; aquí sí deben contar.
  private static Boolean isSameText(String a, String b) {
    if (a == null || b == null) {
      return a == b;
    }
    return a.equals(b);
  }

  private static String joinErrors(List<Database.Error> errors) {
    List<String> messages = new List<String>();
    for (Database.Error err : errors) {
      messages.add(err.getMessage());
    }
    return String.join(messages, '; ');
  }
}
