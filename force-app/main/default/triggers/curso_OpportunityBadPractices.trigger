/**
 * ============================================================================
 *  ⚠️  TRIGGER DE DEMOSTRACIÓN — EJEMPLO DE LO QUE *NO* SE DEBE HACER  ⚠️
 * ============================================================================
 *  Este trigger contiene malas prácticas INTENCIONALES con fines didácticos.
 *  Funciona con 1 registro, pero falla en cargas masivas (>100 registros).
 *  NO usar como referencia ni desplegar en producción.
 * ============================================================================
 */
// ❌ MALA PRÁCTICA #1: Un trigger con TODA la lógica adentro (sin handler/clase).
//    ✅ Correcto: un solo trigger por objeto que delega en una clase handler.
trigger curso_OpportunityBadPractices on Opportunity(
  before insert,
  before update,
  after insert
) {
  // ❌ MALA PRÁCTICA #2: System.debug excesivos y sin nivel de log.
  //    ✅ Correcto: logs puntuales con LoggingLevel o un framework de logging.
  System.debug('***** ENTRANDO AL TRIGGER *****');
  System.debug('***** Trigger.new: ' + Trigger.new);
  System.debug('***** Trigger.old: ' + Trigger.old);

  if (Trigger.isBefore) {
    for (Opportunity opp : Trigger.new) {
      System.debug('***** Procesando opp: ' + opp);

      // ❌ MALA PRÁCTICA #3: No filtra si el campo realmente cambió.
      //    Se recalcula en CADA update y pisa cambios manuales del usuario.
      //    ✅ Correcto: comparar con Trigger.oldMap y procesar solo los cambios.
      if (opp.AccountId != null) {
        // ❌ MALA PRÁCTICA #4: SOQL DENTRO DE UN FOR.
        //    Con 101+ registros: "System.LimitException: Too many SOQL queries: 101".
        //    ✅ Correcto: recolectar AccountIds en un Set y hacer UNA sola consulta a un Map.
        Account acc = [
          SELECT Id, Name, Tier__c
          FROM Account
          WHERE Id = :opp.AccountId
        ];

        // ❌ MALA PRÁCTICA #5: Valores "hardcodeados" en el código.
        //    Cambiar un porcentaje exige desarrollo + despliegue.
        //    ✅ Correcto: leer la configuración desde un Custom Metadata Type
        //       (este proyecto ya tiene Tier_Priority__mdt).
        if (acc.Tier__c == 'Gold') {
          opp.Discount__c = 20;
        } else if (acc.Tier__c == 'Silver') {
          opp.Discount__c = 10;
        } else if (acc.Tier__c == 'Bronze') {
          opp.Discount__c = 5;
        }
      }

      // ❌ MALA PRÁCTICA #6: ID hardcodeado.
      //    Los IDs cambian entre orgs (sandbox ≠ producción) y esto deja de funcionar.
      //    ✅ Correcto: Custom Metadata, Custom Permission o consultar por DeveloperName.
      if (String.valueOf(opp.OwnerId) == '005000000000000AAA') {
        opp.Discount__c = 50;
      }
    }

    // ❌ MALA PRÁCTICA #7: Asumir que solo llega UN registro (Trigger.new[0]).
    //    En cargas masivas solo el primer registro recibe la descripción.
    //    ✅ Correcto: iterar SIEMPRE sobre toda la colección (código "bulkificado").
    Trigger.new[0].Description = 'Procesado por trigger el ' + System.now();
  }

  if (Trigger.isAfter && Trigger.isInsert) {
    for (Opportunity opp : Trigger.new) {
      // ❌ MALA PRÁCTICA #8: DML DENTRO DE UN FOR.
      //    Con 151+ registros: "System.LimitException: Too many DML statements: 151".
      //    ✅ Correcto: agregar las Tasks a una List y hacer UN solo insert fuera del for.
      Task t = new Task(
        WhatId = opp.Id,
        Subject = 'Seguimiento oportunidad ' + opp.Name,
        Status = 'Not Started'
      );
      insert t;

      // ❌ MALA PRÁCTICA #9: Actualizar los MISMOS registros en un trigger "after".
      //    Vuelve a disparar el trigger (before update), consumiendo el doble de SOQL,
      //    y abre la puerta a recursión. Además, otra SOQL y otro DML dentro del for.
      //    ✅ Correcto: modificar los campos en "before", sin DML adicional.
      try {
        Opportunity oppToUpdate = [
          SELECT Id, NextStep
          FROM Opportunity
          WHERE Id = :opp.Id
        ];
        oppToUpdate.NextStep = 'Llamar al cliente';
        update oppToUpdate;
      } catch (Exception e) {
        // ❌ MALA PRÁCTICA #10: catch vacío que "se traga" el error.
        //    Nadie se entera si algo falla; los datos quedan inconsistentes.
        //    ✅ Correcto: registrar el error y/o usar addError() para informar al usuario.
      }
    }
  }

  System.debug('***** SALIENDO DEL TRIGGER *****');
}
