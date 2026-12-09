/**
 * Trigger de Contact. Sin lógica: delega en ContactTriggerHandler,
 * que recibe todos los eventos a través del framework TriggerHandler.
 * Generado por IA: requiere revisión humana.
 */
trigger ContactTrigger on Contact(
  after insert,
  after update,
  after delete,
  after undelete
) {
  new ContactTriggerHandler().run();
}
