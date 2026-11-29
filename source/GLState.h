#pragma once

#include <FFGLSDK.h>

namespace instant
{
/**
	Everything of the host's that a call touches, put back as it was: the
	fleet's `HostGLState`, saved on the way into InitGL, ProcessOpenGL and
	DeInitGL and restored on every way out, the early failures included.

	Why it is needed here: every `ffglex::Scoped*` helper resets to 0 on exit
	rather than restoring, so each frame left the host with no program, no
	vertex array and unit 0 active, whatever it had bound; the print pass binds
	four units in interleaved scopes, which only unwind right for two, so it
	left the capture on unit 1 and the host's own input on unit 2 and unbound
	unit 0; `PassBuffer::Clear` (every take clears the doses) set the clear
	colour to transparent black; and InitGL's quad left no vertex array and no
	array buffer. All measured by `intest --glstate`.

	While drawing, blend, depth, scissor and cull are off and there is no
	unpack buffer: FFGL promises a default state, and these would silently
	blend, clip or redirect a pass if a host broke the promise. A blend left on
	would run the dose ping-pong through the host's blend (its alpha is the
	stop dose, hundreds), a scissor would develop only its box, and a host's
	unpack buffer would turn the null pointer a buffer is allocated from into
	an offset into it.
*/
struct HostGLState
{
	/// The print pass binds units 0 to 3; every other pass binds unit 0.
	static constexpr int kUnits = 4;

	GLint viewport[ 4 ]      = {};
	GLfloat clearColour[ 4 ] = {};
	GLboolean blend = GL_FALSE, depthTest = GL_FALSE, cullFace = GL_FALSE, scissorTest = GL_FALSE;
	GLint program = 0, vertexArray = 0, arrayBuffer = 0, unpackBuffer = 0;
	GLint drawFramebuffer = 0, readFramebuffer = 0;
	GLint unpackAlignment = 4;
	GLint activeTexture   = GL_TEXTURE0;
	GLint textures[ kUnits ] = {};

	HostGLState()
	{
		glGetIntegerv( GL_VIEWPORT, viewport );
		glGetFloatv( GL_COLOR_CLEAR_VALUE, clearColour );
		blend       = glIsEnabled( GL_BLEND );
		depthTest   = glIsEnabled( GL_DEPTH_TEST );
		cullFace    = glIsEnabled( GL_CULL_FACE );
		scissorTest = glIsEnabled( GL_SCISSOR_TEST );
		glGetIntegerv( GL_CURRENT_PROGRAM, &program );
		glGetIntegerv( GL_VERTEX_ARRAY_BINDING, &vertexArray );
		glGetIntegerv( GL_ARRAY_BUFFER_BINDING, &arrayBuffer );
		glGetIntegerv( GL_PIXEL_UNPACK_BUFFER_BINDING, &unpackBuffer );
		glGetIntegerv( GL_DRAW_FRAMEBUFFER_BINDING, &drawFramebuffer );
		glGetIntegerv( GL_READ_FRAMEBUFFER_BINDING, &readFramebuffer );
		glGetIntegerv( GL_UNPACK_ALIGNMENT, &unpackAlignment );
		glGetIntegerv( GL_ACTIVE_TEXTURE, &activeTexture );
		for( int unit = 0; unit < kUnits; ++unit )
		{
			glActiveTexture( static_cast< GLenum >( GL_TEXTURE0 + unit ) );
			glGetIntegerv( GL_TEXTURE_BINDING_2D, &textures[ unit ] );
		}
		glActiveTexture( GL_TEXTURE0 );

		glDisable( GL_BLEND );
		glDisable( GL_DEPTH_TEST );
		glDisable( GL_CULL_FACE );
		glDisable( GL_SCISSOR_TEST );
		//A buffer allocated on a resize is glTexImage2D from a null pointer:
		//with a host's unpack buffer bound that is an offset into it.
		glBindBuffer( GL_PIXEL_UNPACK_BUFFER, 0 );
		glPixelStorei( GL_UNPACK_ALIGNMENT, 4 );
	}

	~HostGLState()
	{
		for( int unit = kUnits - 1; unit >= 0; --unit )
		{
			glActiveTexture( static_cast< GLenum >( GL_TEXTURE0 + unit ) );
			glBindTexture( GL_TEXTURE_2D, static_cast< GLuint >( textures[ unit ] ) );
		}
		glActiveTexture( static_cast< GLenum >( activeTexture ) );
		glUseProgram( static_cast< GLuint >( program ) );
		glBindVertexArray( static_cast< GLuint >( vertexArray ) );
		glBindBuffer( GL_ARRAY_BUFFER, static_cast< GLuint >( arrayBuffer ) );
		glBindBuffer( GL_PIXEL_UNPACK_BUFFER, static_cast< GLuint >( unpackBuffer ) );
		glBindFramebuffer( GL_DRAW_FRAMEBUFFER, static_cast< GLuint >( drawFramebuffer ) );
		glBindFramebuffer( GL_READ_FRAMEBUFFER, static_cast< GLuint >( readFramebuffer ) );
		glPixelStorei( GL_UNPACK_ALIGNMENT, unpackAlignment );
		glViewport( viewport[ 0 ], viewport[ 1 ], viewport[ 2 ], viewport[ 3 ] );
		glClearColor( clearColour[ 0 ], clearColour[ 1 ], clearColour[ 2 ], clearColour[ 3 ] );
		set( GL_BLEND, blend );
		set( GL_DEPTH_TEST, depthTest );
		set( GL_CULL_FACE, cullFace );
		set( GL_SCISSOR_TEST, scissorTest );
	}

	HostGLState( const HostGLState& )            = delete;
	HostGLState& operator=( const HostGLState& ) = delete;

private:
	static void set( GLenum cap, GLboolean on )
	{
		if( on )
			glEnable( cap );
		else
			glDisable( cap );
	}
};

} // namespace instant
