Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.RichTextEditorStyleControlView = React.createClass({
    propTypes: {
        editorRef:React.PropTypes.object,
        editorState:React.PropTypes.object
    },

    getDefaultProps: function () {
        return {
            disabled: false,
            hideStylingOptions:false,
            onEditorUpdate: Utils.emptyFn,
            placeholderText: "Type your text here..."
        };
    },

    getInitialState: function () {
        return {
            editorState: this.props.editorState
        };
    },

    componentDidMount: function () {
        this.isTextEditorEmpty();
    },

    _toggleBlockType: function (blockType) {

        // if(blockType === Draft.RichUtils.getCurrentBlockType(this.props.editorState)){
        //     this.focus();
        //     return;
        // }
        this.onChange(
            Draft.RichUtils.toggleBlockType(
                this.props.editorState,
                blockType
            ), this.focus
        )
    },

    _toggleInlineStyle: function (inlineStyle) {
        this.onChange(
            Draft.RichUtils.toggleInlineStyle(
                this.props.editorState,
                inlineStyle
            ), this.focus
        );
    },

     focus: function () {

     },

    onChange: function (editorState, callback) {
        this.props.editorRef.onChange(editorState, callback);
    },

    isTextEditorEmpty: function () {
        this.props.onEditorUpdate(!this.props.editorState.getCurrentContent().hasText());
    },

    triggerTextSizeSelection: function (option) {
        this.props.editorRef._toggleBlockType(option.render);
    },


    render: function () {
        var questionEditorCls = (this.props.disabled) ? "disabled" : "";
        var timeRequiredOptions = [
            {id: "small", displayValue: S.getLocaleText("widgets.richTextEditor.textSizes.small"),  render: 'unstyled'},
            {id: "normal", displayValue: S.getLocaleText("widgets.richTextEditor.textSizes.normal"),  render: 'header-five'},
            {id: "large", displayValue: S.getLocaleText("widgets.richTextEditor.textSizes.large"),  render: 'header-two'},
            {id: "huge", displayValue: S.getLocaleText("widgets.richTextEditor.textSizes.huge"),  render: 'header-one'}
        ];
        var optionRenderer = function (dropdownItem) {
            return (
                <div className={"user-context-item hidden-xs " + dropdownItem.id}>
                    <div className="item-text text-uppercase">{dropdownItem.displayValue}</div>
                </div>);
        };

        return (
            <div className="editor-controls">
                <SkilltronUI.util.Dropdown onSelect={this.triggerTextSizeSelection}
                    valueRenderFunction={optionRenderer}
                    items={timeRequiredOptions}/>
                <BlockStyleControls editorState={this.props.editorState}
                    onToggle={this.props.editorRef._toggleBlockType}/>
                <InlineStyleControls editorState={this.props.editorState}
                    onToggle={this.props.editorRef._toggleInlineStyle}/>

            </div>
        );
    }
});



StyleButton = React.createClass({
    onToggle: function (e) {
        e.preventDefault();
        this.props.onToggle(this.props.style);
    },

    render: function () {
        var className = 'RichEditor-styleButton', titleCustomCls;
        if (this.props.active) {
            className += ' RichEditor-activeButton';
        }
        if (this.props.cls) {
            titleCustomCls = this.props.cls;
        }
        var content = this.props.label;
        if (this.props.isIcon) {
            content = (
                <AppIcon iconCls={this.props.label}/>
            );
            className += ' RichEditor-icon'
        }

        return (
            <span className={className + " " + titleCustomCls} onMouseDown={this.onToggle} title={titleCustomCls}>
                {content}
            </span>);
    }
});


var BLOCK_TYPES = [
    {label: 'icon-numbered-list', style: 'ordered-list-item', cls: 'Ordered-list'},
    {label: 'icon-bulleted-list', style: 'unordered-list-item'}
];

var BlockStyleControls = function (props) {
    var editorState = props.editorState;
    var selection = editorState.getSelection();
    var blockType = editorState
        .getCurrentContent()
        .getBlockForKey(selection.getStartKey())
        .getType();
    var toRender = [];
    BLOCK_TYPES.map(function (type) {
        toRender.push(
            <StyleButton key={type.label}
                         cls={type.cls}
                         active={type.style === blockType}
                         label={type.label}
                         onToggle={props.onToggle}
                         style={type.style}
                         isIcon={true}/>);
    }, this);

    return (
        <div className="RichEditor-controls list-style">
            {toRender}
        </div>);
};

var INLINE_STYLES = [
    {label: 'B', style: 'BOLD', cls: 'Bold'},
    {label: 'I', style: 'ITALIC', cls: 'Italic'},
    {label: 'U', style: 'UNDERLINE', cls: 'Underline'}
];

var InlineStyleControls = function (props) {
    var currentStyle = props.editorState.getCurrentInlineStyle();
    var toRender = [];
    INLINE_STYLES.map(function (type) {
        toRender.push(
            <StyleButton key={type.label}
                         active={currentStyle.has(type.style)}
                         cls={type.cls}
                         label={type.label}
                         onToggle={props.onToggle}
                         style={type.style}
                         isIcon={false}/>);
    });

    return (
        <div className="RichEditor-controls inline-style">
            {toRender}
        </div>);
};


//var COLORS = [
//{label: 'Red', style: 'red'},
//{label: 'Orange', style: 'orange'},
//{label: 'Yellow', style: 'yellow'},
//{label: 'Green', style: 'green'},
//{label: 'Blue', style: 'blue'},
//{label: 'Indigo', style: 'indigo'},
//{label: 'Violet', style: 'violet'},
//];
//var ColorControls = function(props) {
//var currentStyle = props.editorState.getCurrentInlineStyle();
//var toRender = [];
//COLORS.map(function(type,i){
//    toRender.push(
//        <StyleButton
//            key={i}
//            active={currentStyle.has(type.style)}
//            label={type.label}
//            onToggle={props.onToggle}
//            style={type.style}/>
//    )
// },this)
//return (
//  <div style={styles.controls}>
//    {toRender}
//  </div>
//);
//};
//// This object provides the styling information for our custom color
//// styles.
//
//
//const styles = {
//       controls: {
//         fontFamily: '\'Helvetica\', sans-serif',
//         fontSize: 14,
//         marginBottom: 10,
//         userSelect: 'none',
//       }
//     };
