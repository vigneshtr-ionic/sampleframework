export const QRCodeSessionValidityType = Object.freeze({
  SESSION_START: 'SESSION_START',
  SESSION_END: 'SESSION_END',
  SESSION_BOTH: 'SESSION_BOTH'
})

export const QRCodeSessionValidityOptions = [
  {
    label: S.getLocaleText("skillDetailedView.creation.moduleSettings.QRValidity.sessionStart"),
    name: QRCodeSessionValidityType.SESSION_START,
    id: QRCodeSessionValidityType.SESSION_START,
  },
  {
    label: S.getLocaleText("skillDetailedView.creation.moduleSettings.QRValidity.sessionEnd"),
    name: QRCodeSessionValidityType.SESSION_END,
    id: QRCodeSessionValidityType.SESSION_END,
  },
  {
    label: S.getLocaleText("skillDetailedView.creation.moduleSettings.QRValidity.sessionBoth"),
    name: QRCodeSessionValidityType.SESSION_BOTH,
    id: QRCodeSessionValidityType.SESSION_BOTH,
  },
];

export const MIN_DURA_MINUTES = 1;
export const MAX_DURA_MINUTES = 60;