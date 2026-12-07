/**
 * Tests del panel de cliente clave.
 * Generado por IA: requiere revisión humana.
 */
import { createElement } from "lwc";
import AccountKeyClientPanel, { reduceError } from "c/accountKeyClientPanel";
import { getRecord, notifyRecordUpdateAvailable } from "lightning/uiRecordApi";
import { getObjectInfo } from "lightning/uiObjectInfoApi";
import AccountRevenueEditModal from "c/accountRevenueEditModal";
import { getRelatedListRecords } from "lightning/uiRelatedListApi";
import getKeyClientThreshold from "@salesforce/apex/AccountKeyClientController.getKeyClientThreshold";

const SHOW_TOAST = "lightning__showtoast";
const mockNavigate = jest.fn();

jest.mock("lightning/navigation", () => {
  const Navigate = Symbol("Navigate");
  const NavigationMixin = (Base) =>
    class extends Base {
      [Navigate](pageRef) {
        mockNavigate(pageRef);
      }
    };
  NavigationMixin.Navigate = Navigate;
  return { NavigationMixin };
});

jest.mock(
  "@salesforce/apex/AccountKeyClientController.getKeyClientThreshold",
  () => {
    const { createApexTestWireAdapter } = require("@salesforce/sfdx-lwc-jest");
    return { default: createApexTestWireAdapter(jest.fn()) };
  },
  { virtual: true }
);

jest.mock("c/accountRevenueEditModal", () => ({
  __esModule: true,
  default: { open: jest.fn() }
}));

const THRESHOLD = 1000000;

function objectInfo(updateable) {
  return {
    apiName: "Account",
    fields: { AnnualRevenue: { apiName: "AnnualRevenue", updateable } }
  };
}

/** Panel cargado con un usuario que puede editar AnnualRevenue. */
async function createLoadedComponent(annualRevenue = 400000) {
  const element = createComponent();
  getRecord.emit(accountRecord("Gold", annualRevenue));
  getKeyClientThreshold.emit(THRESHOLD);
  getObjectInfo.emit(objectInfo(true));
  await flush();
  return element;
}

function accountRecord(tier, annualRevenue) {
  return {
    apiName: "Account",
    id: "001000000000001AAA",
    fields: {
      Tier__c: { value: tier, displayValue: tier },
      AnnualRevenue: { value: annualRevenue, displayValue: null }
    }
  };
}

function caseRecord(id, caseNumber, subject, priority) {
  return {
    id,
    fields: {
      Id: { value: id },
      CaseNumber: { value: caseNumber },
      Subject: { value: subject },
      Priority: { value: priority, displayValue: priority }
    }
  };
}

function createComponent() {
  const element = createElement("c-account-key-client-panel", {
    is: AccountKeyClientPanel
  });
  element.recordId = "001000000000001AAA";
  document.body.appendChild(element);
  return element;
}

const q = (element, id) =>
  element.shadowRoot.querySelector(`[data-id="${id}"]`);

async function flush() {
  await Promise.resolve();
  await Promise.resolve();
}

describe("c-account-key-client-panel", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("muestra spinner mientras no hay datos", async () => {
    const element = createComponent();
    await flush();
    expect(
      element.shadowRoot.querySelector("lightning-spinner")
    ).not.toBeNull();
    expect(q(element, "status")).toBeNull();
  });

  it("cuenta por encima del umbral: es cliente clave y umbral alcanzado", async () => {
    const element = createComponent();
    getRecord.emit(accountRecord("Gold", 1500000));
    getKeyClientThreshold.emit(THRESHOLD);
    await flush();

    expect(q(element, "tier").textContent).toBe("Gold");
    expect(q(element, "status").textContent).toContain("c.AKC_KeyClient");
    expect(q(element, "gap").textContent).toContain("c.AKC_ThresholdReached");
    expect(
      q(element, "gap").querySelector("lightning-formatted-number")
    ).toBeNull();
  });

  it("cuenta justo en el umbral cuenta como cliente clave", async () => {
    const element = createComponent();
    getRecord.emit(accountRecord("Silver", THRESHOLD));
    getKeyClientThreshold.emit(THRESHOLD);
    await flush();

    expect(q(element, "status").textContent).toContain("c.AKC_KeyClient");
  });

  it("cuenta por debajo del umbral: muestra lo que le falta", async () => {
    const element = createComponent();
    getRecord.emit(accountRecord("Bronze", 400000));
    getKeyClientThreshold.emit(THRESHOLD);
    await flush();

    expect(q(element, "status").textContent).toContain("c.AKC_NotKeyClient");
    const number = q(element, "gap").querySelector(
      "lightning-formatted-number"
    );
    expect(number.value).toBe(600000);
  });

  it("cuenta sin tier ni facturación: 'Sin nivel' y le falta el umbral completo", async () => {
    const element = createComponent();
    getRecord.emit(accountRecord(null, null));
    getKeyClientThreshold.emit(THRESHOLD);
    await flush();

    expect(q(element, "tier").textContent).toBe("c.AKC_NoTier");
    const number = q(element, "gap").querySelector(
      "lightning-formatted-number"
    );
    expect(number.value).toBe(THRESHOLD);
  });

  it("sin umbral configurado avisa y no afirma que sea cliente clave", async () => {
    const element = createComponent();
    getRecord.emit(accountRecord("Gold", 5000000));
    getKeyClientThreshold.emit(null);
    await flush();

    expect(q(element, "no-threshold")).not.toBeNull();
    expect(q(element, "status")).toBeNull();
  });

  it("lista los casos abiertos e indica si hay más", async () => {
    const element = createComponent();
    getRelatedListRecords.emit({
      records: [
        caseRecord("500000000000001AAA", "00001001", "Falla de acceso", "High"),
        caseRecord("500000000000002AAA", "00001002", null, "Low")
      ],
      nextPageToken: "token"
    });
    await flush();

    const items = q(element, "cases").querySelectorAll("li");
    expect(items).toHaveLength(2);
    expect(items[0].querySelector("lightning-button").label).toBe("00001001");
    expect(items[0].textContent).toContain("Falla de acceso");
    expect(items[0].querySelector("lightning-badge").label).toBe("High");
    expect(items[1].textContent).toContain("c.AKC_NoSubject");
    expect(element.shadowRoot.querySelector("h3").textContent).toContain(
      "(2+)"
    );
  });

  it("filtra solo casos abiertos en la consulta LDS", async () => {
    createComponent();
    await flush();
    const config = getRelatedListRecords.getLastConfig();
    expect(config.relatedListId).toBe("Cases");
    expect(config.where).toContain("IsClosed");
    expect(config.where).toContain("false");
  });

  it("sin casos abiertos muestra el mensaje vacío", async () => {
    const element = createComponent();
    getRelatedListRecords.emit({ records: [], nextPageToken: null });
    await flush();

    expect(q(element, "no-cases")).not.toBeNull();
    expect(element.shadowRoot.querySelector("h3").textContent).toContain("(0)");
  });

  it("error de Apex muestra un toast legible una sola vez", async () => {
    const element = createComponent();
    const handler = jest.fn();
    element.addEventListener(SHOW_TOAST, handler);

    getKeyClientThreshold.error({ message: "Sin acceso a la clase" });
    getKeyClientThreshold.error({ message: "Sin acceso a la clase" });
    await flush();

    expect(handler).toHaveBeenCalledTimes(1);
    expect(handler.mock.calls[0][0].detail.variant).toBe("error");
    expect(handler.mock.calls[0][0].detail.message).toBe(
      "Sin acceso a la clase"
    );
  });

  it("reduceError entrega mensaje genérico si el error no trae texto", () => {
    expect(reduceError({ body: [{ message: "A" }, { message: "B" }] })).toBe(
      "A, B"
    );
    expect(reduceError({})).toBe("c.AKC_GenericError");
    expect(reduceError(undefined)).toBe("c.AKC_GenericError");
  });

  it("navega al caso al hacer clic", async () => {
    const element = createComponent();
    getRelatedListRecords.emit({
      records: [caseRecord("500000000000001AAA", "00001001", "X", "High")]
    });
    await flush();

    element.shadowRoot.querySelector("lightning-button").click();
    expect(mockNavigate).toHaveBeenCalledTimes(1);
    expect(mockNavigate.mock.calls[0][0].attributes.recordId).toBe(
      "500000000000001AAA"
    );
  });

  describe("edición de facturación anual", () => {
    it("muestra la facturación y el botón de editar si el campo es editable", async () => {
      const element = await createLoadedComponent(400000);
      const number = q(element, "revenue").querySelector(
        "lightning-formatted-number"
      );
      expect(number.value).toBe(400000);
      const button = q(element, "edit-revenue");
      expect(button).not.toBeNull();
      expect(button.alternativeText).toBe("c.AKC_EditRevenue");
    });

    it("oculta el botón si el usuario no puede actualizar el campo", async () => {
      const element = createComponent();
      getRecord.emit(accountRecord("Gold", 400000));
      getKeyClientThreshold.emit(THRESHOLD);
      getObjectInfo.emit(objectInfo(false));
      await flush();

      expect(q(element, "revenue")).not.toBeNull();
      expect(q(element, "edit-revenue")).toBeNull();
    });

    it("abre el modal con la cuenta actual", async () => {
      AccountRevenueEditModal.open.mockResolvedValue({ saved: false });
      const element = await createLoadedComponent();

      q(element, "edit-revenue").click();
      await flush();

      expect(AccountRevenueEditModal.open).toHaveBeenCalledTimes(1);
      expect(AccountRevenueEditModal.open.mock.calls[0][0].recordId).toBe(
        "001000000000001AAA"
      );
    });

    it("tras guardar refresca el registro y muestra toast de éxito", async () => {
      AccountRevenueEditModal.open.mockResolvedValue({ saved: true });
      const element = await createLoadedComponent();
      const handler = jest.fn();
      element.addEventListener(SHOW_TOAST, handler);

      q(element, "edit-revenue").click();
      await flush();
      await flush();

      expect(notifyRecordUpdateAvailable).toHaveBeenCalledWith([
        { recordId: "001000000000001AAA" }
      ]);
      expect(handler).toHaveBeenCalledTimes(1);
      expect(handler.mock.calls[0][0].detail.variant).toBe("success");
      expect(handler.mock.calls[0][0].detail.title).toBe(
        "c.AKC_RevenueUpdated"
      );
    });

    it("al cancelar no refresca ni muestra toast", async () => {
      AccountRevenueEditModal.open.mockResolvedValue({ saved: false });
      const element = await createLoadedComponent();
      const handler = jest.fn();
      element.addEventListener(SHOW_TOAST, handler);

      q(element, "edit-revenue").click();
      await flush();

      expect(notifyRecordUpdateAvailable).not.toHaveBeenCalled();
      expect(handler).not.toHaveBeenCalled();
    });

    it("si el modal falla muestra un toast de error legible", async () => {
      AccountRevenueEditModal.open.mockRejectedValue(
        new Error("No se pudo abrir")
      );
      const element = await createLoadedComponent();
      const handler = jest.fn();
      element.addEventListener(SHOW_TOAST, handler);

      q(element, "edit-revenue").click();
      await flush();

      expect(handler).toHaveBeenCalledTimes(1);
      expect(handler.mock.calls[0][0].detail.variant).toBe("error");
      expect(handler.mock.calls[0][0].detail.message).toBe("No se pudo abrir");
    });
  });
});
