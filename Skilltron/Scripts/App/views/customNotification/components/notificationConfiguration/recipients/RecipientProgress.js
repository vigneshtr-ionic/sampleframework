import React, { PropTypes } from "react";
import DisprzCheckbox from "../../../../../components/disprz-components/Checkbox/DisprzCheckbox";

const RecipientProgress = ({ recipientProgressOptions, handleRecipientProgress }) => {
    const renderCheckbox = (option) => {
        const { progressId = 0, isChecked = false } = option;
        return (
            <DisprzCheckbox
                uniqueId={1716140404710}
                key={`${1716140404710}-${progressId}`}
                ctrCls={`recipient-progress-checkbox flex-center`}
                isChecked={isChecked}
                onChange={(e) => handleRecipientProgress(e,option)}
            />
        );
    };

    const renderProgressLabel = (option) => {
        const { progressIcon = "", progressLabel = "" } = option;
        return (
            <div className="recipient-progress-label flex-center">
                <AppIcon iconCls={progressIcon} isNewIcon={true} />
                <span className="progress-label">{progressLabel}</span>
            </div>
        );
    };

    const renderRecipientProgressOptions = () => {
        const options = recipientProgressOptions.map((option) => {            
            const ctrCls = `recipient-progress-item flex-center ${option.requiredCtrCls}`
            return (
                <li key={option.progressId} className={ctrCls}>
                    {renderProgressLabel(option)}
                    {renderCheckbox(option)}
                </li>
            );
        });
        return options;
    };

    return (
        <ul className="recipient-progress-ctr flex-center">
            {renderRecipientProgressOptions()}
        </ul>
    );
};

// Default props
RecipientProgress.defaultProps = {
    recipientProgressOptions: [],
};

// Prop types
RecipientProgress.propTypes = {
    recipientProgressOptions: PropTypes.array.isRequired,
};

export default RecipientProgress;
