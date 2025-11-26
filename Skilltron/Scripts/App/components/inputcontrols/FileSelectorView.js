import React from "react";
import FileSelectionHelper from "../../helpers/FileSelectionHelper";

const FileSelectorView = (props) => {
    const {
        ctrCls,
        customLabel,
        onClickHandler
    } = props;

    return <div className={ctrCls} onClick={onClickHandler}>
        <div className="selection-options">
            <AppIcon iconCls="icon-upload"/>
        </div>
        {customLabel.length && <div className="info-label">{customLabel}</div>}
        {FileSelectionHelper.isImagePasteAllowed() && <div className="footer-note">{S.getLocaleText("inputControls.imageSelectorAndCropper.pasteImageNote")}</div>}
    </div>
}

FileSelectorView.propTypes = {
    ctrCls: React.PropTypes.string,
    onClickHandler: React.PropTypes.func,
    customLabel: React.PropTypes.string
}

FileSelectorView.defaultProps = {
    ctrCls: "",
    onClickHandler: Utils.emptyFn,
    customLabel: ""
}

export default FileSelectorView;