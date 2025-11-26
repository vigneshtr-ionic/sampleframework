import React, { Component } from 'react';
import PropTypes from 'prop-types';
import DisprzSimpleMenu from './disprz-components/SimpleMenu/DisprzSimpleMenu';


class CustomMenu extends Component {
  constructor(props) {
    super(props);
    this.state = {
      isActionMenuOpen: false,
    };
    this.actionMenuRef = null;
    this.setActionMenuRef = (element) => {
      this.actionMenuRef = element;
    };
    this.timerRef = null;
  }

  componentWillUnmount() {
    clearTimeout(this.timerRef);
  }

  toggleMenu = (e) => {
    e.stopPropagation();
    this.setState((prevState) => ({ isActionMenuOpen: !prevState.isActionMenuOpen }));
  };

  closeMenu = () => {
    this.setState({ isActionMenuOpen: false });
  };

  render() {
    const { children, ctrCls, popperCtrCls, canUsePortal, items, onItemClick } = this.props;
    const { isActionMenuOpen } = this.state;

    const TargetEle = React.cloneElement(children, {
      ref: this.setActionMenuRef,
      className: `${children.props.className} ${isActionMenuOpen ? 'active' : ''}`,
      onClick: this.toggleMenu,
    });

    return (
      <div>
        {TargetEle}
        <DisprzSimpleMenu
          ctrCls={ctrCls}
          popperCtrCls={popperCtrCls}
          referenceRef={this.actionMenuRef}
          isVisible={isActionMenuOpen}
          canUsePortal={canUsePortal}
          items={items}
          onChangeVisibility={this.closeMenu}
          onItemClick={onItemClick}
          uniqueId={1742617579511}
        />
      </div>
    );
  }
}

CustomMenu.propTypes = {
  children: PropTypes.element,
  ctrCls: PropTypes.string,
  popperCtrCls: PropTypes.string,
  canUsePortal: PropTypes.bool,
  items: PropTypes.array,
  onItemClick: PropTypes.func,
};

CustomMenu.defaultProps = {
  ctrCls: '',
  popperCtrCls: '',
  canUsePortal: false,
  items: [],
  onItemClick: () => void 0,
};

export default CustomMenu;
