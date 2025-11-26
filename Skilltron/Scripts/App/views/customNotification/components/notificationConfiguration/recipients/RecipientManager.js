import React, { PropTypes } from "react";
import DisprzCheckbox from "../../../../../components/disprz-components/Checkbox/DisprzCheckbox";

const RecipientManager = ({ managerCCOptions, handleRecipientsManager }) => {
    
    const renderCheckbox = (option) => {
        const { managerLabel, managerId, isChecked } = option;
        return (
            <DisprzCheckbox
                uniqueId={1716139893816}
                key={`${1716139893816}-${managerId}`}
                label={managerLabel}
                ctrCls={"checkbox-label flex-center"}
                isChecked={isChecked}
                onChange={(e)=>handleRecipientsManager(e,option)}
            />
        );
    };

    const renderManagerOptions = () => {
        const options = managerCCOptions?.map((option) => (
            <li key={option.managerId} className="recipient-manager-item">
                {renderCheckbox(option)}
            </li>
        ));
        return options;
    };

    return <ul className="recipient-manager-ctr flex-center">{renderManagerOptions()}</ul>;
};

// Default props
RecipientManager.defaultProps = {
    managerCCOptions: [],
};

// Prop types
RecipientManager.propTypes = {
    managerCCOptions: PropTypes.arrayOf(
        PropTypes.shape({
            managerId: PropTypes.number.isRequired,
            managerLabel: PropTypes.string.isRequired
        })
    ).isRequired
};

export default RecipientManager;
