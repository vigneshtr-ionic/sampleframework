import React from 'react';

class AppDrawer extends React.Component {
    render() {
        const { open, onClose, title, children, drawerWidth } = this.props;
        return (
            <div>
                {open && <div className="app-drawer-overlay" onClick={onClose} />}
                <div
                    className={"app-drawer " + (open ? "drawer-open" : "drawer-closed")}
                    style={{ width: drawerWidth }}
                >
                    <div className="app-drawer-header">
                        <span>{title}</span>
                        <button className="app-drawer-close" onClick={onClose}>&times;</button>
                    </div>
                    <div className="app-drawer-body">
                        {children}
                    </div>
                </div>
            </div>
        );
    }
}

class AppDrawerTrigger extends React.Component {
    constructor(props) {
        super(props);
        this.state = { open: props.open || false };
        this.handleToggle = this.handleToggle.bind(this);
        this.handleClose = this.handleClose.bind(this);
    }

    componentDidUpdate(prevProps) {
        if (prevProps.open !== this.props.open) {
            this.setState({ open: this.props.open });
        }
    }

    handleToggle() {
        this.setState(prevState => ({ open: !prevState.open }));
    }

    handleClose() {
        this.setState({ open: false });
        this.props.onClose();
    }

    render() {
        const { title, children, triggerIconCls, drawerWidth } = this.props;
        const triggerBtnClass = this.state.open ? 'trigger-open' : 'trigger-close';
        const triggerWrapperClass = this.state.open ? 'trigger-wrapper-open' : 'trigger-wrapper-close';
        return (
            <div>
                <div className={`trigger-wrapper ${triggerWrapperClass}`} style={{ '--drawer-width': drawerWidth }}>
                    <SkilltronUI.util.Tooltip
                        ctrCls={'tooltip-dark trigger-btn-tooltip'}
                        message={title}
                        position={Skilltron.model.PositionTypes.LEFT}
                    >
                        <AppButton
                            buttonCls={`app-drawer-trigger-btn ${triggerBtnClass}`}
                            buttonIconCls={triggerIconCls}
                            isNewIcon={true}
                            clickHandler={this.handleToggle}
                        />
                    </SkilltronUI.util.Tooltip>
                </div>
                <AppDrawer
                    open={this.state.open}
                    onClose={this.handleClose}
                    title={title}
                    drawerWidth={drawerWidth}
                >
                    {children}
                </AppDrawer>
            </div>
        );
    }
}

AppDrawerTrigger.defaultProps = {
    title: '',
    children: null,
    triggerIconCls: 'icon-note',
    drawerWidth: '45vw',
    open: false,
    onClose: () => {},
};

export default AppDrawerTrigger;
