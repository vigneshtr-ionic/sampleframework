window.AppButton = React.createClass({
    propTypes: {
        buttonLabel: React.PropTypes.string,
        buttonCls: React.PropTypes.string,
        buttonIconCls: React.PropTypes.string,
        buttonIconCtrCls: React.PropTypes.string,
        tooltipText: React.PropTypes.string,
        disabled: React.PropTypes.bool,
        readonly: React.PropTypes.bool,
        buttonData: React.PropTypes.any,
        clickHandler: React.PropTypes.func,
        isResponsive: React.PropTypes.bool,
        buttonLabelColor: React.PropTypes.string,
        buttonIconColor: React.PropTypes.string,
        isNewIcon: React.PropTypes.bool,
        buttonRef: React.PropTypes.oneOfType([React.PropTypes.func, React.PropTypes.object]),
        renderCustomTag: React.PropTypes.func,
        uniqueId: React.PropTypes.oneOfType([React.PropTypes.number, React.PropTypes.string])
    },

    getDefaultProps: function () {
        return {
            buttonLabel: "",
            buttonCls: "",
            buttonIconCls: "",
            buttonIconCtrCls: "",
            clickHandler: Utils.emptyFn,
            buttonData: {},
            buttonIconColor: '',
            buttonLabelColor: '',
            isNewIcon: false,
            renderCustomTag: Utils.emptyFn,
            uniqueId: 1
        };
    },

    handleButtonClick: function (e) {
        if (this.props.disabled === true || this.props.readonly === true) {
            e.stopPropagation();
            return;
        }

        if (this.props.clickHandler) {
            this.props.clickHandler(e, this.props.buttonData);
        }
    },

    render: function () {
        const {renderCustomTag} = this.props;
        var buttonLabel = S.getLocaleText(this.props.buttonLabel, true) || this.props.buttonLabel;
        var iconOnlyCss = (buttonLabel && buttonLabel.length > 0) ? "" : "icon-only";
        var disabledCls = (this.props.disabled === true) ? "btn-disabled" : "";
        var readonlyCls = (this.props.readonly === true) ? "btn-readonly" : "";
        var additionalCls = "{0} {1} {2} {3}".format(iconOnlyCss, disabledCls, readonlyCls, this.props.buttonCls);
        var buttonLabelStyle = {};
        var buttonIcon = "";

        if (this.props.buttonLabelColor != "") {
            buttonLabelStyle = {color: this.props.buttonLabelColor};
        }

        if (buttonLabel && buttonLabel.length > 0) {
            buttonLabel = <span className="app-button-label" style={buttonLabelStyle}>{buttonLabel}</span>;
        }
        if (this.props.buttonIconCls && this.props.buttonIconCls.length) {
            buttonIcon = <AppIcon iconCls={this.props.buttonIconCls}
                                  ctrCls={this.props.buttonIconCtrCls}
                                  iconColor={this.props.buttonIconColor}
                                  isNewIcon={this.props.isNewIcon}
            />;
        }

        var toRender;
        if (this.props.isResponsive !== true) {
            toRender = (
                <button ref={this.props.buttonRef}
                        title={this.props.tooltipText}
                        className={"app-button " + additionalCls}
                        onClick={this.handleButtonClick}
                        data-dz-unique-id={`app-button-${this.props.uniqueId+1743765807982}-button`}>
                    {!!renderCustomTag && renderCustomTag()}
                    {buttonIcon}
                    {buttonLabel}
                    {this.props.children}
                </button>
            );
        } else {
            var responsiveCls = "icon-only {0} {1} {2}".format(disabledCls, readonlyCls, this.props.buttonCls);
            toRender = (
                <div style={{display: "inline-block"}}>
                    <button title={this.props.tooltipText} className={"hidden-xs app-button " + additionalCls}
                            onClick={this.handleButtonClick}
                            data-dz-unique-id={`app-button-${this.props.uniqueId+1743765816149}-button`}>
                        {buttonIcon}
                        {buttonLabel}
                        {this.props.children}
                    </button>
                    <button className={"hidden-sm hidden-md hidden-lg app-button " + responsiveCls}
                            onClick={this.handleButtonClick}
                            data-dz-unique-id={`app-button-${this.props.uniqueId+1743765824391}-button`}>
                        {buttonIcon}
                    </button>
                </div>
            );
        }

        return toRender;
    }
});
