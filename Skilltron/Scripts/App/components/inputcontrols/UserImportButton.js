Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.UserImportButton = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        ctrIconCls:React.PropTypes.string,
        buttonLabel: React.PropTypes.string,
        toolTipLabel: React.PropTypes.string,
        clickHandler: React.PropTypes.func,
        templateDownloadUrl: React.PropTypes.string,
        isCustomImport: React.PropTypes.bool,
        onTemplateImport: React.PropTypes.func,
        disabled: React.PropTypes.bool,
        canShowDropDown: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            ctrIconCls: "icon-questions",
            buttonLabel: "Import",
            toolTipLabel: "",
            clickHandler: Utils.emptyFn,
            templateDownloadUrl: "api/account/getModuleUserImportTemplate",
            isCustomImport: false,
            onTemplateImport: Utils.emptyFn,
            disabled: false,
            canShowDropDown: false
        };
    },

    getInitialState: function () {
        return {
            showToolTip: false
        };
    },

    render: function () {
        var toolTip = "";
        var toolTipClick = this.props.isCustomImport ? this.props.onTemplateImport : this.downloadExcelTemplate;
        if (this.state.showToolTip && !this.props.disabled) {
            toolTip = <div className="position-relative">
                <span className="app-tooltip download-tip">{this.props.toolTipLabel}
                    <a onClick={toolTipClick}>{S.getLocaleText("common.downloadHere")}</a>.
                </span>
            </div>;
        }
        return (<div className={"input-group import-btn-container " + this.props.ctrCls}>
            {!this.props.canShowDropDown ? <AppButton buttonLabel={this.props.buttonLabel}
                    disabled={this.props.disabled}
                    buttonCls={"import-btn " + this.props.ctrCls}
                    clickHandler={this.props.clickHandler}/> : <div className="import-btn" onClick={this.props.clickHandler}>{this.props.buttonLabel}</div>}
            {!this.props.disabled &&
                <div className="input-group-addon">
                    <span onClick={this.showHideToolTip}>
                        <AppIcon ctrCls="clickable-icon" iconCls={this.props.ctrIconCls} buttonCls={"import-info"} />
                    </span>
                </div>
            }
            {toolTip}
            {this.props.canShowDropDown && <div className={"Select-arrow-zone completion-ratio"} onClick={this.props.clickHandler}><span className={"Select-arrow"} /></div>}
        </div>);
    },

    showHideToolTip: function () {
        this.setState({
            showToolTip: !this.state.showToolTip
        });
    },

    downloadExcelTemplate: function (e) {
        e.stopPropagation();
        this.setState({
            showToolTip: false
        }, function () {
            var excelTemplateUrl = Skilltron.app.AppHelper.getServerUrl(this.props.templateDownloadUrl);
            window.open(excelTemplateUrl);
        });

    }
});