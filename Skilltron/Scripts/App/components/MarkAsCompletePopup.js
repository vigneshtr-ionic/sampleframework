import React from "react";
import AlertDialog from "./disprz-components/AlertDialog";

const MarkAsCompletePopup = ({ onAcknowledge, content = null }) => {
  return (
    <AlertDialog
      isVisible={true}
      title={S.getLocaleText("DocumentViewer.title")} 
      content={
        <div className="mark-complete-content">
          {content ? content : S.getLocaleText("DocumentViewer.mandatoryCompletionMessage")}
        </div>
      }
      isDismissible={false}
      type="warning"
      uniqueId={1712025700002} 
      onPositive={onAcknowledge}
      positiveText={S.getLocaleText("DocumentViewer.gotItLabel")} 
      
    />
  );
};

export default MarkAsCompletePopup;

