import { trimText } from "../../helpers/CommonHelper";
import BetaTag from "../BetaTag";
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.EditableExpandingTextAreaControl = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        rows: React.PropTypes.string,
        placeholder: React.PropTypes.string,
        value: React.PropTypes.any,
        showSpinnerPostEdit: React.PropTypes.bool,
        onEditComplete: React.PropTypes.func,
        onEditCancel: React.PropTypes.func,
        mandatory: React.PropTypes.bool,
        defaultDisplayMode: React.PropTypes.number,
        maxCharacter: React.PropTypes.number,
        onEditMode: React.PropTypes.func,
        onEditCompleteWithoutTextChange: React.PropTypes.func,
        iconCls:React.PropTypes.string,
        isNewIcon:React.PropTypes.bool,
        canShowBeta: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            ctrCls: "",
            mandatory: false,
            onEditComplete: Utils.emptyFn,
            onEditCancel: Utils.emptyFn,
            onEditMode: Utils.emptyFn,
            onEditCompleteWithoutTextChange: Utils.emptyFn,
            maxCharacter: null,
            iconCls:"corp-icon-edit-36",
            isNewIcon:false,
            canShowBeta: false
        };
    },

    getInitialState: function () {
        return {
            textValue: this.props.value,
            showSpinner: false,
            displayMode: this.props.defaultDisplayMode || 1 // 1 - Viewing, 2 - Editing
        };
    },

    renderEditabletext: function () {
        var toRender = "";
        if (this.props.mandatory) {
            toRender = <SkilltronUI.util.RequiredField>
                <SkilltronUI.util.ExpandingTextArea rows={this.props.rows} placeholder={this.props.placeholder}
                                                    readonly={false} focused={true}
                                                    onChange={this.updateTextValue} value={this.state.textValue}
                                                    maxCharacter={this.props.maxCharacter}
                />
            </SkilltronUI.util.RequiredField>
        } else {
            toRender = <SkilltronUI.util.ExpandingTextArea rows={this.props.rows} placeholder={this.props.placeholder}
                                                           readonly={false} focused={true}
                                                           onChange={this.updateTextValue} value={this.state.textValue}
                                                           maxCharacter={this.props.maxCharacter}
            />
        }

        return toRender;
    },

    renderBetaTag: function(){
        const { canShowBeta } = this.props;
        const { showSpinner } = this.state;

        if(canShowBeta && !showSpinner)
            return <BetaTag tagCls="activity-beta-tag"/>
    },

    render: function () {
        var editIcon = <AppButton buttonCls="pencil-button-icon"
                                    isNewIcon={this.props.isNewIcon}
                                    buttonIconCls={this.state.textValue ? this.props.iconCls : "icon-add"}
                                    clickHandler={this.enterEditMode}/>,
            spinnerIcon = <div className="loading-spinner"/>,
            tickIcon = <AppButton buttonCls="done-button-icon correction-icon" buttonIconCls="icon-correct"
                                  disabled={!this.state.textValue}
                                  clickHandler={this.acceptTextUpdate}/>,
            crossIcon = <AppButton buttonCls="close-button-icon deletion-icon" buttonIconCls="icon-close-delete"
                                   clickHandler={this.cancelTextUpdate}/>;

        var ctrCls = this.props.ctrCls;

        ctrCls += this.props.canShowBeta ? " beta-ctr" : " ";

        var toRender;
        if (this.state.displayMode === 1) {
            // Developer NOTE: Providing a "key" for SkilltronUI.util.ExpandingTextArea below, only for Viewing state
            // as we need the component and all its children to re-render with new state!!
            toRender = (
                <div className={ctrCls + " editable-expanding-textarea viewing"}>
                    <SkilltronUI.util.ExpandingTextArea rows={this.props.rows} placeholder={this.props.placeholder}
                                                        key={new Date().valueOf()} readonly={true} focused={false}
                                                        onChange={this.updateTextValue} value={this.state.textValue}
                                                        maxCharacter={this.props.maxCharacter}
                    />
                    {this.state.showSpinner ? spinnerIcon : editIcon}
                    {this.renderBetaTag()}
                </div>);
        } else {
            toRender = (
                <div className={ctrCls + " editable-expanding-textarea editing"}>
                    {this.renderEditabletext()}
                    {tickIcon}
                    {crossIcon}
                    {this.renderBetaTag()}
                </div>);

        }

        return toRender;
    },

    updateTextValue: function (newText) {
        const trimmedInput = trimText(newText);
        this.setState({
            textValue: trimmedInput,
        });
    },

    enterEditMode: function (e) {
        e.stopPropagation();
        this.setState({
            displayMode: 2
        }, function () {
            this.props.onEditMode();
        });
    },

    acceptTextUpdate: function (e) {
        e.stopPropagation();
        this.setState({
            displayMode: 1,
            showSpinner: this.props.showSpinnerPostEdit
        });

        var me = this;
        if (this.props.onEditComplete) {
            if (this.state.textValue !== this.props.value) {
                this.props.onEditComplete(this.state.textValue, function () {
                    if (me.state.showSpinner) {
                        me.setState({
                            showSpinner: false
                        });
                    }
                });
            } else {
                me.setState({
                    showSpinner: false
                }, function () {
                    me.props.onEditCompleteWithoutTextChange();
                });
            }
        }
    },

    cancelTextUpdate: function (e) {
        e.stopPropagation();
        this.setState({
            displayMode: 1,
            textValue: this.props.value
        });

        if (this.props.onEditCancel) {
            this.props.onEditCancel();
        }
    }
    
});