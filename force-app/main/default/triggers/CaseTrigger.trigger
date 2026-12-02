/**
 * Trigger de Case. Sin lógica: delega en CaseTriggerHandler (framework TriggerHandler).
 * Generado por IA: requiere revisión humana.
 */
trigger CaseTrigger on Case(before insert, before update) {
  new CaseTriggerHandler().run();
}
