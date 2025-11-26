import React, { Component, PropTypes } from "react";

class SelectDropDown extends Component {
    constructor(props) {
        super(props);
        this.wrapperRef = null;
        this.state = {
            isOpen: false
        };
    }

    componentDidMount() {
        window.addEventListener("mousedown", this.onClickOutside);
    }

    componentWillUnmount() {
        window.removeEventListener("mousedown", this.onClickOutside);
    }

    onClickOutside = (event) => {
        if (!this.wrapperRef?.contains(event.target)) {
            this.setState({
                isOpen: false
            })
        }
    }

    /**
     * This method should be call using ref from parent
     * Call this method to close menu when rendering clickable items using optionRenderer
     */
    closeMenuOnClickOptionItem = (e) => {
        this.setState({
            isOpen: false
        });
    }

    handleDropDownClick = (e) => {
        e.stopPropagation();
        this.setState((prevState) => ({
            isOpen: !prevState.isOpen,
        }));
    };

    handleOptionClick = (e, option) => {
        const { onSelect } = this.props;
        e.stopPropagation();
        this.setState({
            isOpen: false,
        }, () => {
            onSelect(e, option);
        });
    };

    renderNoOptionLabel = () => {
        return (
            <div key={new Date().valueOf()} className="dropdown-item-outer">
                <div className={`dropdown-item`}>
                    {S.getLocaleText("common.noOptionLabel")}
                </div>
            </div>
        )
    }

    renderDropDownItem = (option, optionRenderer, selectedValue) => {
        const canUseOptionRenderer = typeof optionRenderer === "function";
        const optionSelectedCls = selectedValue === option?.value ? " is-selected " : "";
        const optionDisabledCls = option?.isDisabled ? " is-disabled " : "";
        const optionRendererCls = canUseOptionRenderer ? option?.ctrCls : "";
        const optionCtrCls = optionSelectedCls + optionDisabledCls + optionRendererCls;

        return (
            <li key={option.value}
                className={`dropdown-item ${optionCtrCls}`}
                onClick={(e) => this.handleOptionClick(e, option)}
                id={option.value}
            >
                {canUseOptionRenderer ?
                    optionRenderer(option) : <span className="dropdown-item-label">{option?.label}</span>
                }
            </li>
        )
    }

    renderDropdownItems = () => {
        const { options, optionRenderer, value } = this.props
        return options?.length > 0 ?
                    options?.map((option) => { return (this.renderDropDownItem(option, optionRenderer, value)) })
                        : this.renderNoOptionLabel()
    }

    renderDropDownMenu = () => {
        return (
            <div className={`dropdown-menu-ctr`}>
                <ul className="dropdown-menu">
                    {this.renderDropdownItems()}
                </ul>
            </div>
        )
    }

    renderDropDownButton = () => {
        const { placeholder, options, value } = this.props;
        const { isOpen } = this.state;
        const selectedOption = options?.find((option) => option?.value === value) || null
        const buttonOpenedCls = isOpen ? " dropdown-opened " : "";

        return (
            <div
                className={`dropdown-button-ctr ${buttonOpenedCls}`}
                onClick={(e) => this.handleDropDownClick(e, value)}
            >
                <div className="select-placeholder">
                    {selectedOption ? selectedOption?.label : placeholder}
                </div>
                <div className="arrow-zone">
                    <span className={`arrow`}></span>
                </div>
            </div>
        )
    }

    render() {
        const { isOpen } = this.state;
        const dropdownDisabledCls = this.props.isDisabled ? " disable-dropdown " : "";
        return (
            <div className={`dropdown-component ${dropdownDisabledCls}`} ref={(element) => this.wrapperRef = element}>
                {this.renderDropDownButton()}
                {isOpen &&
                    <div className={`dropdown-menu-outer-ctr`}>
                        {this.renderDropDownMenu()}
                    </div>
                }
            </div>
        );
    }
}

export default SelectDropDown;

SelectDropDown.propTypes = {
    placeholder: PropTypes.string,
    isDisabled: PropTypes.bool,
    options: PropTypes.array,
    value: PropTypes.any,
    onSelect: PropTypes.func,
    optionRenderer: PropTypes.func
};

SelectDropDown.defaultProps = {
    placeholder: S.getLocaleText("common.selectLabel"),
    isDisabled: false,
    options: [],
    value: null,
    onSelect: Utils.emptyFn,
    optionRenderer: null
};
