import React, { PropTypes } from "react";
import { versionAutomationId } from "../enum/VersionAutomationId";
import { trimText } from "../../../helpers/CommonHelper";

class ModuleVersionDeletionView extends React.Component{
    constructor(props) {
        super(props);
        this.state = {
            deleteInputText: "",
            isDeleteDisabled: false
        };
    }

    renderHeader() {
        const { versionToDelete} = this.props;
        const headerTxt = S.getLocaleText("versioning.trainerView.deletion.deleteVersionLabel")
                                .format(versionToDelete.label)
        return (
            <div className="delete-version-header-ctr">
                <AppIcon iconCls="wavy-info-icon" isNewIcon={true} />
                <span className="header-txt">{headerTxt}</span>
            </div>
        )
    }

    renderDeleteButton() {
        return (
            <AppButton buttonCls="app-footer-button delete-btn"
                buttonLabel={S.getLocaleText("common.delete")}
                clickHandler={this.handleDeleteModuleVersion}
            />
        )
    }

    renderCancelButton() {
        const { onModalClose} = this.props;
        return (
            <AppButton buttonCls="app-footer-button cancel-btn"
                buttonLabel={S.getLocaleText("common.cancelButton")}
                clickHandler={()=> onModalClose(null)}
            />
        )
    }

    renderActionButtons() {
        return (
            <div className="delete-version-footer">
                {this.renderCancelButton()}
                {this.renderDeleteButton()}
            </div>
        );
    }

    renderDeleteConfirmationText() {
        const { moduleData, versionToDelete} = this.props;
        const deleteModuleWithVersion = S.getLocaleText("versioning.trainerView.deletion.deleteModuleWithVersion")
                                            .format(versionToDelete?.value, moduleData?.name)
        const sanitizedText = deleteModuleWithVersion.sanitizeForXSS();
        return (
            <div className="delete-version-alert-text">
                <div className="version-module-text" dangerouslySetInnerHTML={{ __html: sanitizedText }}>
                </div>
                <div className="version-cannot-recover-text">
                    {S.getLocaleText("versioning.trainerView.deletion.versionNotRecoverable")}
                </div>
            </div>
        )
    }

    handleDeleteModuleVersion = () => {
        const { handleDeleteVersion, versionToDelete} = this.props;
        const { deleteInputText = ""} = this.state;        
        const isDeleteEnabled = this.isValidConfirmationText(deleteInputText);
        if(isDeleteEnabled){
            this.setState({
                isDeleteDisabled: false
            })
            handleDeleteVersion(versionToDelete)
        }else{
            this.setState({
                isDeleteDisabled: true
            })
        }
    }

    handleDeleteInputChange = (text) => {     
        const {deleteInputText =""} = this.state   
        const trimmedInput = trimText(text);
        if(trimmedInput == deleteInputText?.trim()){
            return;
        }
        this.setState({
            deleteInputText: trimmedInput,
            isDeleteDisabled: false
        });
    }

    isValidConfirmationText(text) {
        return text && text.toLowerCase() === this.inputConfirmationText.DELETE.toLowerCase()
    }

    renderDeleteConfirmationForm() {
        const { deleteInputText = "", isDeleteDisabled = false } = this.state;
        const warningCls = (isDeleteDisabled) ?  " text-box-warning " : ""
        return (
            <SkilltronUI.util.RequiredField
                ctrCls={" half-width delete-version-field "}
                labelItem={S.getLocaleText("versioning.trainerView.deletion.deleteVersionInputFieldName")}>
                <SkilltronUI.util.ActionInput 
                    ctrCls={`input-item delete-version-input-form ${warningCls}`}
                    value={deleteInputText}
                    onChange={this.handleDeleteInputChange}
                    placeholder={S.getLocaleText("common.enterText")}
                    />
            </SkilltronUI.util.RequiredField>
        );
    }

    renderConfirmationContent() {
        return (
            <div className="delete-version-content">
                {this.renderDeleteConfirmationText()}
                {this.renderDeleteConfirmationForm()}
            </div>
        );
    }

    render() {
        return (
            <div id={versionAutomationId.DELETEVERSIONMODAL} className="delete-version-overlay-ctr" >
                {this.renderHeader()}
                {this.renderConfirmationContent()}
                {this.renderActionButtons()}
            </div>
        )
    }

    inputConfirmationText = {
        DELETE:S.getLocaleText("versioning.trainerView.deletion.versionDeleteText")
    }
}

ModuleVersionDeletionView.propTypes = {
    onModalClose: PropTypes.func,
    handleDeleteVersion: PropTypes.func,
    moduleData: PropTypes.object,
    versionToDelete: PropTypes.object
}

ModuleVersionDeletionView.defaultProps = {
    onModalClose: Utils.emptyFn,
    handleDeleteVersion: Utils.emptyFn,
    moduleData: {},
    versionToDelete:{}
}

export default ModuleVersionDeletionView;