Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

BackgroundColorPicker = React.createClass({
    onClick :function(value){
        Skilltron.app.AppHelper.fire("draftjs:colorPickerSelected",this.props.getEditorState(),true);
        this.props.onOverrideContent(undefined);
    },
    render: function () {
        var styleValue = "#fff";
        var styleArray = this.props.getEditorState().getCurrentInlineStyle().toList()._tail;
        if(styleArray){
            var currentStyle = styleArray.array;
            var colorArray = currentStyle.filter(function(style){
                return (style.indexOf("bg-") !== -1)
            });
            styleValue = colorArray[colorArray.length-1];
            if(styleValue){
                styleValue = styleValue.substring(3);
                styleValue = "#"+styleValue;
            }else{
                styleValue = "#fff";
            }
        }
        return (
            <div className="draftJsToolbar__buttonWrapper__1Dmqh" onClick={this.onClick}>
                <div className="draftJsToolbar__button__qi1gf text-color">
                    <div className="label-name">B</div>
                    <div style={{height:"5px",backgroundColor:styleValue}}/>
                </div>
            </div>
        );
    }
});

var ColorPicker = React.createClass({
    onClick :function(){
        Skilltron.app.AppHelper.fire("draftjs:colorPickerSelected",this.props.getEditorState(),false);
        this.props.onOverrideContent(undefined);
    },
    render: function () {
        var styleValue = "#000";
        var styleArray = this.props.getEditorState().getCurrentInlineStyle().toList()._tail;
        if(styleArray){
            var currentStyle = styleArray.array;
            var colorArray = currentStyle.filter(function(style){
                return (style.indexOf("color-") !== -1)
            });
            styleValue = colorArray[colorArray.length-1];
            if(styleValue){
                styleValue = styleValue.substring(6);
                styleValue = "#"+styleValue;
            }else{
                styleValue = "#000";
            }
        }

        return (
            <div className="draftJsToolbar__buttonWrapper__1Dmqh" onClick={this.onClick}>
                <div className="draftJsToolbar__button__qi1gf text-color">
                    <div className="label-name">T</div>
                    <div style={{height:"5px",backgroundColor:styleValue}}/>
                </div>
            </div>
        );
    }
});

SkilltronUI.util.RichTextEditor = React.createClass({
    propTypes: {
        rawDataForEditor: React.PropTypes.string,
        disabled: React.PropTypes.bool,
        hideStylingOptions:React.PropTypes.bool,
        onEditorUpdate: React.PropTypes.func,
        placeholderText: React.PropTypes.string,
        onEditorLoaded: React.PropTypes.func,
        isActive:React.PropTypes.bool,
        onBackgroundColorChange:React.PropTypes.func,
        ctrCls:React.PropTypes.string,
        isCurrentEditorContentEmpty:React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            disabled: false,
            hideStylingOptions:false,
            onEditorUpdate: Utils.emptyFn,
            placeholderText: "Type your text here...",
            onEditorLoaded: Utils.emptyFn,
            isActive:false,
            onBackgroundColorChange:Utils.emptyFn,
            ctrCls:"",
            isCurrentEditorContentEmpty:Utils.emptyFn
        };
    },

    getInitialState: function () {
        var inlineToolbarPlugin;
        if(this.props.hideStylingOptions){
            inlineToolbarPlugin = createInlineToolbarPlugin.default({
                structure: [
                    draftJsButtons.BoldButton,
                    draftJsButtons.ItalicButton,
                    draftJsButtons.UnderlineButton,
                    draftJsButtons.HeadlineOneButton,
                    draftJsButtons.HeadlineTwoButton,
                    draftJsButtons.HeadlineThreeButton,
                    ColorPicker,
                    BackgroundColorPicker
                ]
            });
        }
        return {
            editorState: this.props.rawDataForEditor ?
                Draft.EditorState.createWithContent(Draft.convertFromRaw(JSON.parse(this.props.rawDataForEditor))) :
                Draft.EditorState.createEmpty(),
                isEditorFocused:false,
                isColorPickerShown:false,
                inlineToolbarPlugin:inlineToolbarPlugin
        };
    },

    componentDidMount: function () {
        this.isTextEditorEmpty();
        this.props.onEditorLoaded();
        Skilltron.app.AppHelper.bind("draftjs:colorPickerSelected", this.enablePicker);
    },
    componentWillUnmount: function(){
        Skilltron.app.AppHelper.unbind("draftjs:colorPickerSelected", this.enablePicker);

    },

    _toggleBlockType: function (blockType) {
        this.onChange(
            Draft.RichUtils.toggleBlockType(
                this.state.editorState,
                blockType
            ), this.focus
        )
    },

    _toggleInlineStyle: function (inlineStyle) {
        this.onChange(
            Draft.RichUtils.toggleInlineStyle(
                this.state.editorState,
                inlineStyle
            ), this.focus
        );
    },

    focus: function () {
        this.setState({isEditorFocused:true},function(){
            this.refs["editor"].focus();
        });
    },

    onChange: function (editorState) {
        this.setState({editorState: editorState}, function () {
            this.isTextEditorEmpty();
            // if (callback) {
            //     callback();
            // }
        });
    },

    //call this function to get draftjs object and stringify it to sore in db
    getEditorContentDefinition: function () {
        return Draft.convertToRaw(this.state.editorState.getCurrentContent());
    },

    isTextEditorEmpty: function () {
        this.props.onEditorUpdate(!this.state.editorState.getCurrentContent().hasText());
        this.props.isCurrentEditorContentEmpty(Draft.convertToRaw(this.state.editorState.getCurrentContent()).blocks[0]?.text.trim()==="")
    },

    triggerTextSizeSelection: function (option) {
        this._toggleBlockType(option.render);
    },

    getEditorState:function(){
        return this.state.editorState;
    },

    closeModal:function(){
        // e.preventDefault();
        this.setState({isColorPickerShown:false});
    },

    enablePicker:function(editorState,isBackground){
        var isEditorFocused = (editorState === this.state.editorState);
        if(isEditorFocused){
            this.setState({isColorPickerShown:true,isBackground:isBackground});
        }
    },
    setColor:function(color){
        var currentStyle = this.state.editorState.getCurrentInlineStyle();
        if (!currentStyle.has(color)) {
            var safeName = color.replace('#', '');
            var label = 'color-';
            if(this.state.isBackground){
                this.props.onBackgroundColorChange(color);
            }else{
                var newState = Draft.RichUtils.toggleInlineStyle(this.state.editorState, label + safeName);
                this.onChange(newState);
            }
            this.setState({isColorPickerShown:false,isBackground:false});
        }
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

        // If the user changes block type before entering any text, we can
        // either style the placeholder or hide it. Let's just hide it now.
        var className = "";
        var contentState = this.state.editorState.getCurrentContent();
        if (!contentState.hasText()) {
            if (contentState.getBlockMap().first().getType() !== 'unstyled') {
                className += " RichEditor-hidePlaceholder";
            }
        }
        var textEditorControls = "";
        if(!this.props.disabled && !this.props.hideStylingOptions && this.state.isEditorFocused){
            textEditorControls = (
                <div className="editor-controls">
                <SkilltronUI.util.Dropdown onSelect={this.triggerTextSizeSelection}
                valueRenderFunction={optionRenderer}
                items={timeRequiredOptions}/>
                <BlockStyleControls editorState={this.state.editorState}
                onToggle={this._toggleBlockType}/>
                <InlineStyleControls editorState={this.state.editorState}
                onToggle={this._toggleInlineStyle}/>
                </div>
            );
        }

        var colorPicker = "";
        if(this.state.isColorPickerShown){
            colorPicker = (
                <ColorPickerModel
                   theme={{ backgroundColor: '#fff',color: '#404040',highlight: '#faeBd7'}}
                   editorState={this.state.editorState}
                   closeModal={this.closeModal}
                   setColor = {this.setColor}
                 />
            );
        }
        var plugins = [];
        if(this.state.inlineToolbarPlugin){
            plugins = [this.state.inlineToolbarPlugin];
        }

        var colors = ['#191919', '#3B3738', '#161616', '#000000', '#2B2B2B', '#404040', '#585858', '#191919', '#C63D0F', '#DE1B1B', '#FF4136', '#B22222', '#7D1935', '#B71427', '#FF0000', '#E44424', '#9370DB', '#B10DC9', '#FF69B4', '#FFC0CB', '#FFD700', '#DAA520', '#D9853B', '#FF851B', '#FFA500', '#FF9009', '#FF8C00', '#FF7F50', '#FFF056', '#FFDC00', '#FFE658', '#F3FAB6', '#005A31', '#A8CD1B', '#CBE32D', '#ADFF2F', '#3D9970', '#2ECC40', '#00FF00', '#118C4E', '#228B22', '#E9E581', '#C1E1A6', '#A2AB58', '#00008B', '#4A96AD', '#6DBDD6', '#67BCDB', '#191970', '#0074D9', '#7FDBFF', '#39CCCC', '#AAAAAA', '#DDDDDD', '#DFE2DB', '#ECECEA', '#FDF3E7', '#FEFBEC', '#F6F6F6', '#FFFFFF', '#FAEBD7', '#F5F5F5', '#F8F8FF', '#FFFAF0'];


        var styleMap = {};
        colors.map(function (c, i) {
          styleMap['color-' + c.replace('#', '')] = { color: c };
          styleMap['bg-' + c.replace('#', '')] = { background: c };
        });


        return (
            <div className={"rich-text-editor-container {0}".format(this.props.ctrCls)}>
                <div className="editor-container">
                    <div className={"editor-body " + questionEditorCls + className} onClick={this.focus}>
                        {this.getInlineToolBar()}
                        <DraftEditor.default editorState={this.state.editorState}
                            ref={"editor"}
                            plugins={plugins}
                            readOnly={this.props.disabled}
                            placeholder={this.props.placeholderText}
                            customStyleMap={styleMap}
                            onChange={this.onChange}/>
                        {colorPicker}
                    </div>
                    {textEditorControls}
                </div>
            </div>);
    },
    getInlineToolBar:function(){
        if(this.props.isActive && !this.state.isColorPickerShown && this.state.inlineToolbarPlugin && this.refs["editor"]){
            return <div className="inline-toolbar-wrapper"><div className="inline-toolbar"><this.state.inlineToolbarPlugin.InlineToolbar /></div></div>;
        }
        return;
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
        <div className="RichEditor-controls">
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
        <div className="RichEditor-controls">
            {toRender}
        </div>);
};


ColorPickerModel = React.createClass({
    setColor: function (color) {
        this.props.setColor(color);
    },

    render: function () {
        return (
          <div className='ld-color-picker-modal-wrapper'>
            <Picker setColor={this.setColor} closeModal={this.props.closeModal} />
          </div>
        )
    }
});

Picker = React.createClass({
    closeModal:function(e){
        this.props.closeModal();
    },
    render: function () {
        var colors = ['#191919', '#3B3738', '#161616', '#000000', '#2B2B2B', '#404040', '#585858', '#191919', '#C63D0F', '#DE1B1B', '#FF4136', '#B22222', '#7D1935', '#B71427', '#FF0000', '#E44424', '#9370DB', '#B10DC9', '#FF69B4', '#FFC0CB', '#FFD700', '#DAA520', '#D9853B', '#FF851B', '#FFA500', '#FF9009', '#FF8C00', '#FF7F50', '#FFF056', '#FFDC00', '#FFE658', '#F3FAB6', '#005A31', '#A8CD1B', '#CBE32D', '#ADFF2F', '#3D9970', '#2ECC40', '#00FF00', '#118C4E', '#228B22', '#E9E581', '#C1E1A6', '#A2AB58', '#00008B', '#4A96AD', '#6DBDD6', '#67BCDB', '#191970', '#0074D9', '#7FDBFF', '#39CCCC', '#AAAAAA', '#DDDDDD', '#DFE2DB', '#ECECEA', '#FDF3E7', '#FEFBEC', '#F6F6F6', '#FFFFFF', '#FAEBD7', '#F5F5F5', '#F8F8FF', '#FFFAF0'];
        var toRender = [];
        var me = this;
        toRender = colors.map(function(c,i){
            return(< div className='ld-color-picker-item' style={{backgroundColor:""+c}} key={i} onClick={function(){me.props.setColor(c)}} />);
        },this);

        return (
          <div className='ld-color-picker-wrapper'>
            <div className='ld-color-picker-close-wrapper' onClick={this.closeModal}>
              <svg width='24' height='24' viewBox='0 0 24 24' className='ld-color-picker-close'>
                <g fill='currentColor' fillRule='evenodd'>
                  <path d='M16.95 5.636l1.414 1.414L7.05 18.364 5.636 16.95z' />
                  <path d='M16.95 18.364l1.414-1.414L7.05 5.636 5.636 7.05z' />
                </g>
              </svg>
            </div>

            <div className='ld-color-picker'>
                {toRender}
            </div>
          </div>
        )
    }
});
