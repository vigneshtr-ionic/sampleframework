import React, { PureComponent, PropTypes } from "react";
import { ApprovalWorkflowMode, ApprovalWorkflowRequestType, ApproversMappingType } from "../../../model/enum/ApprovalWorkflowEnum";
import BetaTag from "../../../components/BetaTag";

class ApprovalWorkflowEntityMapping extends PureComponent {

    constructor(props) {
        super(props);
    }

    getWorkflowOptionsList = () => {
        return this.props.workflowList.map(workflow => {
            return {
                label: workflow.workflowName,
                value: workflow.workflowId,
                isDefault: workflow.isDefault
            }
        })
    }
    
    optionRenderer = (dropdownItem) => {
        return <div className="select-item">
            {dropdownItem.label}
            {dropdownItem.isDefault && 
                <div className="default-tab">{S.getLocaleText("admin.userDefinedFields.fieldTypes.string")}</div>}
        </div>
    }

    onWorkflowChange = (workflow, hasDefaultWorkflow) =>{
        if(workflow || !hasDefaultWorkflow)
            this.props.onWorkflowChange(workflow);
    }

    getApprovalModeName = (approvalMode) => {
        switch(approvalMode){
            case ApprovalWorkflowMode.SEQUENTIAL:
                return S.getLocaleText("approvalWorkflow.modes.sequential");
            case ApprovalWorkflowMode.PARALLEL:
                return S.getLocaleText("approvalWorkflow.modes.parallel");
            default:
                return ""

        }
    }

    getApprovalRequestType = (requestType) => {
        switch(requestType){
            case ApprovalWorkflowRequestType.SELF:
                return S.getLocaleText("approvalWorkflow.requestTypes.self");
            case ApprovalWorkflowRequestType.PUSH:
                return S.getLocaleText("approvalWorkflow.requestTypes.push");
            case ApprovalWorkflowRequestType.BOTH:
                return S.getLocaleText("approvalWorkflow.requestTypes.both");
            default:
                return "";  
        }
    }

    renderWorkflowRequestDetails = () => {
        var { selectedWorkflowId, workflowListDetails } = this.props;
        if(workflowListDetails[selectedWorkflowId]){
            var { approvalMode, requestType } = workflowListDetails[selectedWorkflowId];

            return <div className="request-type">
                <div className="workflow-details-item">{this.getApprovalModeName(approvalMode)}</div>
                <span className="separator">|</span>
                <div className="workflow-details-item">{this.getApprovalRequestType(requestType)}</div>
            </div>
        }
    }

    getApproverItems = (approverMappings, approvalMode) => {
        var { managerTypes } = this.props;
        const separator = approvalMode === ApprovalWorkflowMode.SEQUENTIAL ? ">" : "|";
        var toRender = []; 
        approverMappings
            .sort((x, y)=> x.orderNo - y.orderNo)
            .forEach((approver, index) => {
                if(approver.mappingType == ApproversMappingType.MANAGER || approver.mappingType == 1){
                    toRender.push(
                        <div className="approver-item">
                            {managerTypes.find(manager => manager.managerTypeId === approver.managerType)?.managerTypeName}
                        </div>
                    )
                }
                else if(approver.mappingType == ApproversMappingType.CUSTOM || approver.mappingType == 2) {
                    toRender.push(
                        <div className="approver-item">{approver.userName}</div>
                    )
                }

                if(index < approverMappings.length - 1){
                    toRender.push(<div className="separator">{separator}</div>);
                }
            })

        return toRender;
    }
    

    renderApproversDetails = () => {
        var { selectedWorkflowId, workflowListDetails } = this.props;
        if(workflowListDetails[selectedWorkflowId]){
            var { approverMappings, approvalMode } = workflowListDetails[selectedWorkflowId];
            return <div className="approvers-list">
                {this.getApproverItems(approverMappings, approvalMode)}
            </div>
        }
    }

    renderWorkflowDetails = () => {
        var { selectedWorkflowId, workflowListDetails, workflowList } = this.props;
        if(workflowListDetails[selectedWorkflowId] && workflowList.some(workflow => workflow.workflowId == selectedWorkflowId)){
            return <div className="selected-workflow-info">
                    {this.renderWorkflowRequestDetails()}
                    {this.renderApproversDetails()}
                </div>
        }
    }

    render() {
        var { onCostChange, entityCost , workflowList} = this.props;
        const hasDefaultWorkflow = workflowList.some(workflow => workflow.isDefault);
        return <div className="approval-workflow-entity-mapping">
            <div className="approval-workflow-block">
                <div className="approval-header">
                    {S.getLocaleText("approvalWorkflow.approvalWorkflowText")}
                        <SkilltronUI.util.Tooltip
                            ctrCls={"workflow-tooltip copy-to-clipboard"}
                            message={S.getLocaleText("approvalWorkflow.moduleMappingInfo.workflowCriteria")}
                            position={Skilltron.model.PositionTypes.RIGHT}>
                            <AppIcon iconCls="icon-info" ctrCls="info-icon"/>
                        </SkilltronUI.util.Tooltip>
                </div>
                <SelectControl 
                    className={"approval-workflow-select"}
                    options={this.getWorkflowOptionsList()}
                    optionRenderer={this.optionRenderer}
                    placeholder={S.getLocaleText("common.selectLabel")}
                    onChange={(workflow) => this.onWorkflowChange(workflow, hasDefaultWorkflow)}
                    clearable={!hasDefaultWorkflow}
                    value={this.props.selectedWorkflowId}
                />
                {this.renderWorkflowDetails()}
            </div>
            <div className="module-cost">
                <div className="module-cost-header">
                    {S.getLocaleText("approvalWorkflow.moduleCost")}
                        <SkilltronUI.util.Tooltip
                            ctrCls={"workflow-tooltip copy-to-clipboard"}
                            message={S.getLocaleText("approvalWorkflow.moduleMappingInfo.moduleCost")}
                            position={Skilltron.model.PositionTypes.RIGHT}>
                            <AppIcon iconCls="icon-info" ctrCls="info-icon"/>
                        </SkilltronUI.util.Tooltip>
                </div>
                <SkilltronUI.util.ActionInput ctrCls="input-item module-cost"
                                                placeholder={S.getLocaleText("approvalWorkflow.moduleCost")}
                                                allowOnlyNumbers={true}
                                                onChange={onCostChange}
                                                value={entityCost || null}/>
            </div>
        </div>
    }
}

ApprovalWorkflowEntityMapping.propTypes = {
    user: PropTypes.object.isRequired,
    workflowList: PropTypes.array,
    selectedWorkflowId: PropTypes.string,
    managerTypes: PropTypes.array,
    workflowListDetails: PropTypes.object,
    onWorkflowChange: PropTypes.func,
    onCostChange: PropTypes.func,
    entityCost: PropTypes.number
}

ApprovalWorkflowEntityMapping.defaultProps = {
    workflowList: [],
    selectedWorkflowId: null,
    managerTypes: [],
    workflowListDetails: {},
    entityData: {},
    onCostChange: Utils.emptyFn
}

export default ApprovalWorkflowEntityMapping;