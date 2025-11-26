Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.EmptyDataView = React.createClass({

    propTypes: {
        displayMsg: React.PropTypes.string,
        displayAddBtn: React.PropTypes.bool,
        displayImportBtn: React.PropTypes.bool,
        onAdd: React.PropTypes.func,
        onImport: React.PropTypes.func,
        promptForExcelImport: React.PropTypes.func,
        ctrCls: React.PropTypes.string,
        displayType: React.PropTypes.string,
        iconCls: React.PropTypes.string.isRequired,
        btnLabel: React.PropTypes.string,
        btnCls: React.PropTypes.string,
        btnIconCls: React.PropTypes.string,
        helpVideoLink: React.PropTypes.string,
        imageUrl: React.PropTypes.string,
        importBtnLbl: React.PropTypes.string,
        toolTipLabel: React.PropTypes.string,
        isNewIcon: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            displayMsg: "",
            displayType: "",
            displayAddBtn: false,
            displayImportBtn: false,
            ctrCls: "",
            onAdd: Utils.emptyFn,
            onImport: Utils.emptyFn,
            promptForExcelImport: Utils.emptyFn,
            btnLabel: "",
            btnCls: "",
            btnIconCls: "",
            helpVideoLink: "",
            imageUrl:"",
            importBtnLbl:"",
            toolTipLabel:"",
            isNewIcon: false
        };
    },

    render: function () {
        // provide displayType or displayMsg
        var msg = this.props.displayMsg || S.getLocaleText("widgets.emptyDataView.defaultDisplayMessage").format(this.props.displayType);
        var addButton = "";
        var importBtn = "";
        if (this.props.displayAddBtn) {
            addButton = <AppButton buttonLabel={this.props.btnLabel || "common.addYourFirst"}
                                   buttonCls={this.props.btnCls}
                                   buttonIconCls={this.props.btnIconCls || "icon-add2"}
                                   clickHandler={this.props.onAdd}/>;
        }
        if(this.props.displayImportBtn){
            importBtn= <SkilltronUI.util.UserImportButton ctrCls={"secondary-button"}
                            buttonLabel={ this.props.importBtnLbl || S.getLocaleText("learningTeams.form.importBtnLabel")}
                            clickHandler={this.props.promptForExcelImport}
                            isCustomImport={true}
                            onTemplateImport= {this.props.onImport}
                            toolTipLabel={ this.props.toolTipLabel || S.getLocaleText("learningTeams.form.downloadImportTemplate")}/>;
        }
        return (
            <div className={"empty-data-view-ctr " + this.props.ctrCls}>
                {this.props.imageUrl !== "" ? <SkilltronUI.util.SlickImage imageUrl={this.props.imageUrl} /> : <AppIcon ctrCls="body-icon not-themed" iconCls={this.props.iconCls} isNewIcon={this.props.isNewIcon}/>}
                <div className="summary-text text-center">{msg}</div>
                <div className={"buttons-ctr"}>
                    {importBtn}
                    {addButton}
                    {this.props.helpVideoLink ? <SkilltronUI.util.PlatformHelpTrigger helpVideoLink={this.props.helpVideoLink} /> : ""}
                </div>
            </div>
        );
    }

});
