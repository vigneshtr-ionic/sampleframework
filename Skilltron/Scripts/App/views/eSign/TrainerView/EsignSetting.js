import React, { Component } from 'react';
import PropTypes from 'prop-types';
import BetaTag from '../../../components/BetaTag';
import SkillModule from '../../../model/skill/SkillModule';

class EsignSetting extends Component {
    constructor(props) {
        super(props);
        this.state = this.getInitialState();
    }

    getInitialState = () => ({
        selectedTemplate: this.props.moduleData.eSignatureTemplate ,
        enableCheckbox: this.props.moduleData.eSignatureState != SkillModule.eSignatureState.NOT_STARTED,
    });

    renderEsignTitle = () => {
        const { isBeta } = this.props;
        return (
            <div className="esign-name-ctr">
                <div className="esign-name">
                    {S.getLocaleText("eSignature.trainerView.eSignTitle")}
                </div>
                {isBeta && <BetaTag tagCls="esign-beta-tag" />}
            </div>
        );
    };

    handleCheckBoxUpdate = () => {
        const { enableCheckbox } = this.state;
        const {moduleData,onModuleDataChange} =  this.props
        const newState =  !enableCheckbox
        if (newState){
            this.setState({
                enableCheckbox: newState,
            },() =>{
                moduleData.setEsignatureState(SkillModule.eSignatureState.IN_PROGRESS)
                onModuleDataChange(moduleData);
            })  
        }
        else{
            this.setState({
                enableCheckbox: newState,
                selectedTemplate: null
            }, ()=>{
                moduleData.setEsignatureState(SkillModule.eSignatureState.NOT_STARTED)
                moduleData.setEsignatureTemplate(null)
                onModuleDataChange(moduleData);
            })  
        }
    };

    renderEsignDescription = () => {
        const moduleData = this.props.moduleData;
        const disabled =  moduleData.isModulePublished()
        return (
            <div className={`esign-description-ctr ${disabled ? "not-allowed" :""}`}>
                <div className="settings-rows">
                    <SkilltronUI.util.Checkbox
                        checkBoxLabel={S.getLocaleText("eSignature.trainerView.esignDescription")}
                        onCheckboxChange={this.handleCheckBoxUpdate}
                        checked={this.state.enableCheckbox}
                        disabled = {disabled}
                    />
                </div>
                {this.renderEsignTemplateDropdown()}
            </div>
        )
    };

    getTemplateOptions = () => (
        [...this.props.esignaturesTemplates].map((template) => ({
            value: template.signatureId,
            label: template.actionName,
        }))
    );

    optionRenderer = (dropdownItem) => (
        <div className="drop-down-ctr" title={dropdownItem.label}>
            <div className="text-field">{dropdownItem.label}</div>
        </div>
    );

    handleEsignatureTemplateSelect = (templateData) => {
        const esignState = !templateData ? SkillModule.eSignatureState.IN_PROGRESS :  SkillModule.eSignatureState.COMPLETED
        const {moduleData,onModuleDataChange} =  this.props;
        this.setState({
            selectedTemplate: templateData,
        },()=>{
            moduleData.setEsignatureState(esignState);
            moduleData.setEsignatureTemplate(templateData);
            onModuleDataChange(moduleData);
        });
    };

    renderEsignTemplateDropdown = () => {
        const disabled =  this.props.moduleData.isModulePublished()
        const showErrorMessage = !this.state.selectedTemplate && this.state.enableCheckbox;

        return (
            <div className='drop-down-error-ctr' title={this.state.selectedTemplate?.label}>
                <SelectControl
                value={this.state.selectedTemplate}
                placeholder={S.getLocaleText("eSignature.trainerView.selectTemplatePlaceholder")}
                className={`esign-select ${!this.state.enableCheckbox ? "hide" : ''} ${showErrorMessage ? "error" :""}`}
                options={this.getTemplateOptions()}
                onChange={this.handleEsignatureTemplateSelect}  
                optionRenderer={this.optionRenderer}
                disabled = {disabled}
                />
                <div className="drop-down-error">
                    <div className={`error-text ${showErrorMessage ? "" :"hide"}`}>
                        {S.getLocaleText("common.inCompleteDropDownErrorMessage")}
                    </div>
                </div>
            </div>
        )
    };

    render() {
        return (
            <div className="esign-trainer-ctr esign-setting-ctr">
                {this.renderEsignTitle()}
                {this.renderEsignDescription()}
            </div>
        );
    }
}

EsignSetting.propTypes = {
    isBeta: PropTypes.bool,
    moduleData: PropTypes.object,
    onModuleDataChange: PropTypes.func,
    esignaturesTemplates : React.PropTypes.array
};

EsignSetting.defaultProps = {
    moduleData: {},
    onModuleDataChange: () => {},
    isBeta: false,
    esignaturesTemplates: []
};

export default EsignSetting;
