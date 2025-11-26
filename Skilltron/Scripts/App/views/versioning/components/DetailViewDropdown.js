import React, { Component, PropTypes } from "react";
import InfoIconTooltip from "../../../components/InfoIconTooltip";
import { getVersionOptionsList } from "../helper/VersioningHelper";
import VersioningSettingType from "../../../model/enum/VersioningSettingType";
import { versionAutomationId } from "../enum/VersionAutomationId";
class DetailViewDropdown extends Component {
    constructor(props) {
        super(props);
        this.state = {
            selectedVersionId: this.props.moduleData?.moduleId
        };
    }

    handleVersionChange = ({value = null}) => {
        const { onVersionChange } = this.props;
        this.setState({
            selectedVersionId: value
        },()=> onVersionChange(value));
    }

    renderVersionDropdown = () => {
        const options= getVersionOptionsList(this.props.moduleData, false, false)?.map(({label, moduleId})=>({label: label , value: moduleId }));
        const isDisabled = options.length <= 1;
        let hideDropdownCtrCls = isDisabled ? "hide-menu" : " ";

        const optionRenderer = (dropdownItem)=> {
            return (<div className="module-version-item hidden-xs ">
                <div className="item-text">{dropdownItem.label}</div>
            </div>);
        }

        return (
            <SelectControl
                className={`detail-view-dropdown ${hideDropdownCtrCls}`}
                value={this.state.selectedVersionId}
                placeholder = {S.getLocaleText("common.loading")}
                options={options}
                optionRenderer={optionRenderer}
                onChange={this.handleVersionChange}
                searchable={false}
                clearable={false}
                disabled={isDisabled}
            />
        )
    }
    renderTooltip = () =>{
        const { moduleData } = this.props;
        const canRenderTooltip = moduleData?.versionAssignmentType === VersioningSettingType.ASSIGN_ENROLLED_AND_UPCOMING;
        const tooltipMessage = S.getLocaleText("versioning.learnerView.detailViewTooltipMessage");

        return canRenderTooltip &&(
            <InfoIconTooltip tooltipMessage={tooltipMessage} position={Skilltron.model.PositionTypes.BOTTOM} tooltipCls={"detail-view-tooltip"}/>
        )
    }

    render() {
        const { ctrCls } = this.props;
        return (
            <div id={versionAutomationId.DETAILVIEWDROPDOWN} className ={ `detail-view-dropdown-ctr ${ctrCls}`}>
                {this.renderVersionDropdown()}
                {this.renderTooltip()}
            </div>
        );
    }
}

export default DetailViewDropdown;

DetailViewDropdown.propTypes = {
    ctrCls: PropTypes.string,
    moduleData : PropTypes.object,
    onVersionChange: PropTypes.func
};

DetailViewDropdown.defaultProps = {
    ctrCls: "",
    onVersionChange: Utils.emptyFn
};
