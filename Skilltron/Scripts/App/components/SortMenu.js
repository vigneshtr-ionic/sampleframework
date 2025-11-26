import React, {Component, PropTypes} from 'react';

class SortMenu extends Component {
    constructor(props) {
        super(props);

        this.wrapperRef = null;
        this.state = {
            isOpen: false
        }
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

    onClickSortButton = () => {
        this.setState((state) => {
            return {
                isOpen: !state.isOpen
            }
        })
    }

    onClickOption = (selectedOption, sortOption) => {
        const {onSelectOption} = this.props;
        const isDescending = sortOption && selectedOption.value === 'Desc'
        const value = isDescending ? `${sortOption.value}${selectedOption.value}` : sortOption ? sortOption.value : selectedOption.value;
        const label = sortOption ? `${sortOption.label} - ${selectedOption.label}` : selectedOption.label;
        const option = {
            label,
            value
        }
        this.setState({
            isOpen: false
        }, () => {
            if (value !== this.props.selectedOption.value) {
                onSelectOption(option)
            }
        })
    }

    /**
     * If we change itemHeight in this function then we need to change height in
     * sort-option-item and sort-option-item:before
     */
    calculateHeight = () => {
        const {options, maxHeight} = this.props;
        const itemHeight = 44;
        const marginHeight = 2;
        let menuHeight = marginHeight;
        options.some(option => {
            menuHeight += itemHeight;
            menuHeight += option.orderOptions.length * itemHeight;
            return menuHeight > maxHeight;
        })
        return menuHeight > maxHeight ? maxHeight : menuHeight;
    }

    renderOrderOptionItem = (option, isSelected, sortOption) => {
        return <div key={option.value}
                    className={'sort-option-item'}
                    onClick={() => this.onClickOption(option, sortOption)}>
            <span className={'sort-option-label'}> {option.label} </span>
            <SkilltronUI.util.Checkbox checked={isSelected} cls={"radio"}/>
        </div>
    }

    renderOrderOptionList = (option, isSortSelected) => {
        const {selectedOption} = this.props;
        return <div className={'sort-option-with-order-option-item-container'} key={option.value}>
            <div className={'sort-option-with-order-option-item'}>
                <span className={'sort-option-label order-option-label'}> {option.label} </span>
            </div>
            <div className={'order-option-list'}>
                {option.orderOptions.map(orderOption => {
                    let isOrderSelected = false;
                    if (isSortSelected) {
                        isOrderSelected = selectedOption.value.includes('Desc') ? selectedOption.value.includes(orderOption.value) : orderOption.value === 'Asc';
                    }
                    return this.renderOrderOptionItem(orderOption, isOrderSelected, option)
                })}
            </div>
        </div>
    }

    renderSortOptionItem = (option) => {
        const {selectedOption} = this.props;
        const isSortSelected = selectedOption.value.includes(option.value);
        if (option.orderOptions.length > 0) {
            return this.renderOrderOptionList(option, isSortSelected);
        } else {
            return this.renderOrderOptionItem(option, isSortSelected, null);
        }
    }

    renderSortButton = () => {
        const {isOpen} = this.state;
        const {selectedOption} = this.props;
        return (
            <div className={'sort-button'}
                 onClick={this.onClickSortButton}>
                <span className={'sort-text'}> {selectedOption.label} </span>
                <AppIcon
                    iconCls={'icon-next-resp'}
                    ctrCls={`sort-button-arrow ${isOpen ? 'active' : ''}`}
                    isNewIcon={true}/>
            </div>
        )
    }

    renderMenuList = () => {
        const {options} = this.props;
        const {isOpen} = this.state;
        const menuMaxHeight = this.calculateHeight();
        return (
            <Scrollbars
                className={`sort-menu-scroll-container ${isOpen ? 'active' : ''}`}
                style={{maxHeight: isOpen ? menuMaxHeight : 0}}>
                <div className={`sort-menu-container ${isOpen ? 'active' : ''}`}>
                    {options.map(option => this.renderSortOptionItem(option))}
                </div>
            </Scrollbars>
        )
    }

    render() {
        return (
            <div ref={(element) => this.wrapperRef = element}
                 className={'sort-container'}>
                {this.renderSortButton()}
                {this.renderMenuList()}
            </div>
        )
    }
}

SortMenu.propTypes = {
    options: PropTypes.array,
    selectedOption: PropTypes.object,
    onSelectOption: PropTypes.func,
    maxHeight: PropTypes.number
}

SortMenu.defaultProps = {
    options: [],
    selectedOption: null,
    onSelectOption: Utils.emptyFn,
    maxHeight: 355
}

export default SortMenu;
