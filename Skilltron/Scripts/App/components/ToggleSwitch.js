import React, { PropTypes } from "react";

const ToggleSwitch = ({ 
    onChange, 
    ctrCls, 
    isChecked, 
    isDisabled 
}) => {

    const handleSwitch = (e) => {
        e.stopPropagation();
        onChange(e.target.checked);
    }

    const disabledCls = isDisabled ? "disable-switch" : ""

    return (
        <div  id="toggleSwitch" className={`toggle-switch-ctr ${ctrCls} ${disabledCls}`}>
            <input
                type="checkbox"
                className="toggle-switch"
                onChange={handleSwitch}
                checked={isChecked}
                disabled={isDisabled}
            />
        </div>
    )
}

ToggleSwitch.propTypes = {
    onChange: PropTypes.func,
    ctrCls: PropTypes.string,
    isChecked: PropTypes.bool,
    isDisabled: PropTypes.bool
}
ToggleSwitch.defaultProps = {
    onChange: Utils.emptyFn,
    ctrCls: "",
    isChecked: false,
    isDisabled: false
};

export default ToggleSwitch;
