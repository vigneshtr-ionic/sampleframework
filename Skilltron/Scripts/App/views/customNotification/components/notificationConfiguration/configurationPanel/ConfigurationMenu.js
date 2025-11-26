import React, { PropTypes } from "react";
import { getNotificationConfigOptions } from "../../../helper/ConstantsHelper";

const ConfigurationMenu = ({ selectedConfigId, onStepChange, moduleData, completedSteps }) => {

    const renderConfigMenuItem = (item, index) => {
        const { configIcon = "", configLabel = "", configId = 0 } = item;
        const isActive = selectedConfigId === configId;
        const isCompleted = completedSteps.has(index + 1);
        const isControlled = moduleData?.moduleType === Skilltron.model.skill.SkillModule.ModuleTypes.CLASSROOM;
        return (
            <li
                key={`${configLabel}-${configId}`}
                className={`configuration-menu-item ${isActive ? 'active-menu' : isControlled ?  isCompleted ? 'completed-menu' : 'disabled-menu' : ''} `}
            >
                <div className={'menu-item'}
                     onClick={()=>!isActive && onStepChange(index + 1)}
                >
                    <AppIcon iconCls={configIcon} isNewIcon={true} />
                    <span className="configuration-menu-name">{configLabel}</span>
                </div>
            </li>
        );
    };

    const renderConfigMenu = () => {
        const configurationMenuItems = getNotificationConfigOptions(moduleData?.moduleType)
        return (
            <ul className="configuration-menu">
                {configurationMenuItems.map(renderConfigMenuItem)}
            </ul>
        );
    };

    return <div className="configuration-menu-ctr">{renderConfigMenu()}</div>;
};

ConfigurationMenu.propTypes = {
    selectedConfigId: PropTypes.number.isRequired,
    handleConfig: PropTypes.func,
    moduleData: PropTypes.object,
    completedSteps: PropTypes.object
};

ConfigurationMenu.defaultProps = {
    selectedConfigId: 0,
    handleConfig: ()=>{},
    moduleData: {},
    completedSteps: null
};

export default ConfigurationMenu;
