import AlertDialog from "./disprz-components/AlertDialog";

const EarlyCompletionWarningPopup = ({ onConfirm, onCancel }) => {
  return (
    <AlertDialog
      isVisible={true}
      title={S.getLocaleText("earlyCompletion.title")}
      content={
        <div className="early-warning-content">
          {S.getLocaleText("earlyCompletion.message.line1")}
          <p>{S.getLocaleText("earlyCompletion.message.line2")}</p>
        </div>
      }
      isDismissible={false}
      type="warning"
      uniqueId={1712025600001} 
      onPositive={onConfirm}
      onNegative={onCancel}
      positiveText={
        S.getLocaleText("earlyCompletion.confirmButton")
      }
      negativeText={
        S.getLocaleText("earlyCompletion.continueButton")
      }
      ctrCls={"disprz-dialogbox early-completion-popup"}
    />
  );
};

export default EarlyCompletionWarningPopup;
