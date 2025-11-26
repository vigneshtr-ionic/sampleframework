Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.EditableItemPatternMixin = {

    getInitialState: function() {
        return {
            toShowSpinner: false,
            displayMode: 1 // 1 - Viewing, 2 - Editing
        };
    },

    renderEditablePattern: function (options) {
        options = options || {};
        var pencilIcon = <AppButton buttonCls="pencil-button-icon" buttonIconCls="icon-edit"
                                    clickHandler={options.onEdit || Utils.emptyFn}/>,
            spinnerIcon = <div className="loading-spinner"/>,
            tickIcon = <AppButton buttonCls="done-button-icon" buttonIconCls="icon-correct"
                                  clickHandler={options.onAcceptEdit || Utils.emptyFn}/>,
            crossIcon = <AppButton buttonCls="close-button-icon" buttonIconCls="icon-close-delete"
                                   clickHandler={options.onCancelEdit || Utils.emptyFn}/>,
            deleteIcon = <AppButton buttonCls="close-button-icon secondary-button" buttonIconCls="icon-remove"
               clickHandler={options.onDeleteEdit || Utils.emptyFn}/>;;

        var toRender;
        if (this.state.displayMode === 1) {
            toRender = <div className={options.ctrCls || ""}>{this.state.toShowSpinner ?  spinnerIcon : pencilIcon}</div>
        } else {
            toRender = (
                <div className={options.ctrCls || ""}>
                    {tickIcon}
                    {deleteIcon}
                    {crossIcon}
                </div>);
        }
        return toRender;
    },

    enterEditMode: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            displayMode: 2
        });
    },

    exitEditMode: function (e) {
        if (e) {
            e.stopPropagation();
        }
        this.setState({
            displayMode: 1,
            toShowSpinner: false
        });
    },

    showSpinner: function (callback) {
        this.setState({
            displayMode: 1,
            toShowSpinner: true
        }, callback || Utils.emptyFn);
    },

    hideSpinner: function (callback) {
        this.setState({
            toShowSpinner: false
        }, callback || Utils.emptyFn);
    }

};

