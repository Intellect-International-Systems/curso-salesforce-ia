/**
 * Trigger de Account. Sin lógica: delega en AccountTriggerHandler,
 * que recibe todos los eventos a través del framework TriggerHandler.
 * Generado por IA: requiere revisión humana.
 */
trigger AccountTrigger on Account(
  before insert,
  before update,
  before delete,
  after insert,
  after update,
  after delete,
  after undelete
) {
  new AccountTriggerHandler().run();
}
