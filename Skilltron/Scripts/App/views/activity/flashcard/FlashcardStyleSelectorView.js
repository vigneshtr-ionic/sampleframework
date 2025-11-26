Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view");

SkilltronUI.view.FlashcardStyleSelectorView = React.createClass({
    // mixins: [SkilltronUI.mixin.DataFetchAndDisplayMixin],
    propTypes: {
        selectedPageItemData: React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
        };
    },

    getInitialState: function () {
        return {
            editorRef:null
        };
    },

    componentDidMount:function(){
        Skilltron.app.AppHelper.bind("flashactivity:editorLoaded", this.setEditorValue);
    },
    componentWillUnmount: function () {
        Skilltron.app.AppHelper.unbind("flashactivity:editorLoaded",this.setEditorValue);
    },


    render: function () {

        var editorStyleController = "";
        if(this.state.editorRef){
            editorStyleController = (
                <SkilltronUI.util.RichTextEditorStyleControlView
                    editorRef = {this.state.editorRef}
                    editorState = {this.state.editorRef.getEditorState()}
                    />
            );
        }
        return(
            <div className="style-selector">
            {editorStyleController}
            </div>
        );
    },

    setEditorValue:function(data){
        this.setState({editorRef:data});
    }
});
