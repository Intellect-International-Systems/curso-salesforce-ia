/**
 * Trigger de Account. Sin lógica: delega en AccountTriggerHandler.
 * Generado por IA: requiere revisión humana.
 */
trigger AccountTrigger on Account(before insert, before update, after update) {
  new AccountTriggerHandler().run();
}
