Utils.namespace("Skilltron.model.flashcard");

Skilltron.model.flashcard.FlashcardPageItem = (function () {

    var FlashcardPageItemClass = function (config) {
        config = config || {};
        this.pageItemId = config.pageItemId || new Date().valueOf();
        this.itemSequence =  config.itemSequence || 0;
        this.itemType = config.itemType;
        this.itemContent = (config.itemContent)? JSON.parse(config.itemContent) : null;
        this.isNew = config.isNew || false;
        this.itemMediaResource = config.itemMediaResource || "";
        this.consumableMediaResourceUrl = config.consumableMediaResourceUrl || "";
        this.itemMetaData = (config.itemMetaData)? JSON.parse(config.itemMetaData) : {};
        this.__initProperties();
    };


    Utils.extend(FlashcardPageItemClass.prototype, {
        __initProperties: function(){
            if( this.isImage() &&
                (!this.itemContent || 
                !this.itemContent.primaryImage) &&
                !!this.itemMediaResource){
                this.setPrimaryImageUrl({
                    url: this.itemMediaResource,
                    consumableUrl: this.consumableMediaResourceUrl 
                });
            }
        },

        initFlashActivity:function(pageCollection){
            return pageCollection;
        },

        setImageUrl:function(data){
            this.itemMediaResource = data.url;
            this.consumableMediaResourceUrl = data.consumableUrl;
            if(!this.itemContent || !this.itemContent.primaryImage){
                this.__initProperties(data);
            }
        },

        setPrimaryImageUrl: function(data){
            this.itemContent = Utils.extend(this.itemContent || {}, {
                primaryImage: data                
            })
        },

        getPrimaryImageUrl: function(){
            if(this.itemContent && this.itemContent.primaryImage){
                return this.itemContent.primaryImage.consumableUrl;
            } else {
                return this.consumableMediaResourceUrl;
            }
        },

        getPrimaryImageRelativeUrl: function(){
            if(this.itemContent && this.itemContent.primaryImage){
                return this.itemContent.primaryImage.url;
            } else {
                return this.itemMediaResource;
            }
        },

        setVideoUrl:function(data){
            this.itemMediaResource = data.url;
            this.consumableMediaResourceUrl = data.consumableUrl;
        },

        setAudioUrl:function(data){
            this.itemMediaResource = data.url;
            this.consumableMediaResourceUrl = data.consumableUrl;
        },

        setItemContent:function(data){
            this.itemContent = data;
        },

        setItemMetaData (data) {
            this.itemMetaData = data;
        },

        getItemMetaData () {
            return this.itemMetaData;
        },

        getTextValue:function(){
            if(this.itemContent){
                return JSON.stringify(this.itemContent);
            }
            return "";
        },

        getItemContent: function(){
            return this.itemContent;
        },

        getBackgroundOpacity: function(){
            if(this.itemContent){
                return parseInt(this.itemContent.backgroundOpacity || 0);
            }
            return 0;
        },

        setBackgroundGradientDirection: function(value){
            this.itemContent = Utils.extend((this.itemContent || {}), {
                backgroundGradientDirection: value
            });
        },

        getBackgroundGradientDirection: function(){
            return (this.itemContent && this.itemContent.backgroundGradientDirection)
                || FlashcardPageItemClass.GRADIENT_DIRECTION.NONE;
        },

        setBackgroundOpacity: function(value){
            this.itemContent = Utils.extend((this.itemContent || {}), {
                backgroundOpacity: value
            });
        },
        
        getImageUrl:function(){
            return this.consumableMediaResourceUrl|| "";
        },


        getVideoUrl:function(){
            return this.consumableMediaResourceUrl|| "";
        },


        getAudioUrl:function(){
            return this.consumableMediaResourceUrl|| "";
        },

        getSerializedContent:function(){
            return JSON.stringify(this.itemContent);
        },

        isAudio: function(){
            return this.itemType === FlashcardPageItemClass.TYPE.AUDIO;
        },

        isText: function(){
            return this.itemType === FlashcardPageItemClass.TYPE.TEXT;
        },

        isImage: function(){
            return this.itemType === FlashcardPageItemClass.TYPE.IMAGE;            
        },
        
        getBackgroundColor:function(){
            if(this.itemContent){
                return this.itemContent.backgroundColor;
            }
            return 'transparent';
        },

        isEmpty: function(){
            var types = FlashcardPageItemClass.TYPE;
            var isEmpty = false;
            switch (this.itemType) {
                case types.TEXT:
                    //ASSUMPTION: Older implementation of flashcard text is ignored and 
                    //marked as valid irrespective of the content
                    if(this.itemContent && typeof this.itemContent.htmlContent !== "undefined"){
                        content = this.itemContent.htmlContent;
                        var el = document.createElement('div');
                        el.innerHTML = content;
                        //below code is to remove line break &#8203; added by froala
                        text = el.innerText.trim().replace(/​/g, '');
                        isEmpty = text === '';
                    }
                    break;
                case types.IMAGE:
                case types.VIDEO:
                case types.AUDIO:
                    isEmpty = !this.itemMediaResource;
                default:
                    break;
            }
            return isEmpty;
        },
        isVertical: function(){
            return !!(this.getItemContent() || {}).isVertical;
        }
    });

    FlashcardPageItemClass.TYPE = {
        TEXT  : 1,
        IMAGE : 2,
        VIDEO : 3,
        AUDIO : 4
    };

    FlashcardPageItemClass.GRADIENT_DIRECTION = {
        NONE : 1,
        TOP_TO_BOTTOM: 2,
        BOTTOM_TO_TOP: 3
    }

    return FlashcardPageItemClass;

})();

module.exports = Skilltron.model.flashcard.FlashcardPageItem;
