class Toast extends React.Component {

    componentDidMount() {
        const {autoDismiss, autoDismissTime, onClose} = this.props;
        if (autoDismiss) {
            setTimeout(() => {
                onClose()
            }, autoDismissTime)
        }
    }

    renderHeaderWithoutTitle = () => {
        return (
            <div className={"toast-header"}>
                {this.renderIcon()}
                {this.renderMessage()}
                {this.renderCloseIcon()}
            </div>
        )
    }

    renderHeaderWithTitle = () => {
        return (
            <div className={"toast-header"}>
                {this.renderIcon()}
                {this.renderTitle()}
                {this.renderCloseIcon()}
            </div>
        )
    }

    renderHeader = () => {
        const {showTitle} = this.props;
        if (showTitle) {
            return this.renderHeaderWithTitle()
        } else {
            return this.renderHeaderWithoutTitle()
        }
    }

    renderIcon = () => {
        const {type, showTitle} = this.props;
        const showTitleClassName = showTitle ? "" : "hide-title-icon";
        return (
            <AppIcon
                ctrCls={`icon-controller ${showTitleClassName}`}
                iconCls={`icon-${type}-toast`}
                isNewIcon={true}/>
        );
    }

    renderTitle = () => {
        const {showTitle, title, type} = this.props;
        let titleText = ''
        if (showTitle) {
            titleText = title !== '' ? title : type.charAt(0).toUpperCase() + type.slice(1).toLowerCase();
            return (
                <div className={"toast-header-title"}>
                    {titleText}
                </div>
            )
        }
    }

    renderMessage = () => {
        const {message, showTitle} = this.props;
        const showTitleClassName = showTitle ? "" : "hide-title-message";
        return (
            <div className={`toast-message ${showTitleClassName}`}>
                {message}
            </div>
        );
    }

    renderCloseIcon = () => {
        const {showCloseIcon, onClose} = this.props;
        if (showCloseIcon) {
            return <span className="toast-close-icon" onClick={onClose}>
                <AppIcon
                    iconCls={"icon-close"}
                    isNewIcon={true}
                />
            </span>
        }
    }

    renderActionButton = () => {
        const {showActionButton, onClickAction, actionButtonText} = this.props;
        if (showActionButton) {
            return <div className="toast-action-btn" onClick={onClickAction}>
                {actionButtonText}
            </div>
        }
    }

    render() {
        const {toastId, position, type, showTitle, ctrCls} = this.props;
        if(this.props.children) {
            return <div id={toastId}
                className={`toast-container ${position} ${type} ${ctrCls}`}>
                {this.props.children}
            </div>
        }
        return (
            <div id={toastId}
                 className={`toast-container ${position} ${type} ${ctrCls}`}>
                {this.renderHeader()}
                {showTitle && this.renderMessage()}
                {this.renderActionButton()}
            </div>
        );
    }
}

Toast.Position = {
    BOTTOM_RIGHT: 'bottom-right',
    BOTTOM_LEFT: 'bottom-left',
    TOP_LEFT: 'top-left',
    TOP_RIGHT: 'top-right',
    TOP_CENTER: 'top-center',
    BOTTOM_CENTER: 'bottom-center'
}

Toast.Type = {
    SUCCESS: 'success',
    FAIL: 'fail',
    WARNING: 'warning',
    INFO: 'info',
    NEUTRAL: 'neutral',
}

Toast.propTypes = {
    /**
     * Toast id
     */
    toastId: React.PropTypes.number.isRequired,

    /**
     * Header title of the toast. Default value based in toastType.
     */
    title: React.PropTypes.string,

    /**
     * Show title
     */
    showTitle: React.PropTypes.bool,

    /**
     * Toast message
     */
    message: React.PropTypes.string,

    /**
     * Type of the toast
     */
    type: React.PropTypes.oneOf(Object.values(Toast.Type)).isRequired,

    /**
     * Position of the toast
     */
    position: React.PropTypes.oneOf(Object.values(Toast.Position)).isRequired,

    /**
     * Dismiss toast automatically based on autoDismiss Time
     */
    autoDismiss: React.PropTypes.bool,

    /**
     * Dismiss time for close toast automatically in ms.
     */
    autoDismissTime: React.PropTypes.number,

    /**
     * Callback function when toast is dismiss
     */
    onClose: React.PropTypes.func,

    /**
     * Callback function when action button clicks
     */
    onClickAction: React.PropTypes.func,

    // Visibility of the close icon
    showCloseIcon: React.PropTypes.bool,

    // Visibility of the action button
    showActionButton: React.PropTypes.bool,

    // Action button value
    actionButtonText: React.PropTypes.string,

    // ClassName to Add custom style for toast
    ctrCls: React.PropTypes.string,

    // Children to render inside the toast
    children: React.PropTypes.node
}

Toast.defaultProps = {
    title: '',
    message: '',
    showTitle: true,
    type: Toast.Type.WARNING,
    position: Toast.Position.BOTTOM_RIGHT,
    autoDismiss: true,
    autoDismissTime: 3000,
    onClose: Utils.emptyFn,
    onClickAction: Utils.emptyFn,
    showCloseIcon: false,
    showActionButton: false,
    actionButtonText: '',
    ctrCls:'',
    children: null
}

export default Toast;
