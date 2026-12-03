/**
 * Mock mínimo de lightning/modal (sfdx-lwc-jest no trae stub).
 * Replica que "label" es propiedad pública del modal, como en LightningModal real.
 * Generado por IA: requiere revisión humana.
 */
import { LightningElement, api } from "lwc";

export const mockClose = jest.fn();

export default class LightningModal extends LightningElement {
  @api label;
  @api size;
  @api description;
  disableClose = false;

  close(result) {
    mockClose(result);
  }
}
